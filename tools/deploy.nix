{
  writeShellApplication,
  symlinkJoin,
  runCommand,
  colmena,
  nvd,
  nix-output-monitor,
  jq,
  coreutils,
}:
let
  deploy = writeShellApplication {
    name = "deploy";
    runtimeInputs = [
      colmena
      nvd
      nix-output-monitor
      jq
      coreutils
    ];
    text = ''
      # A transparent front-end for colmena.
      #
      # Every argument is passed through to `colmena` verbatim, so `deploy` is
      # invoked exactly like `colmena` (`deploy apply --on @infra`,
      # `deploy apply-local --sudo`, `deploy build --on foo`, ...). A bare
      # `deploy` with no arguments means `apply-local --sudo` (rebuild this
      # machine). The only thing added is a pre-flight: the targeted hosts are
      # built as one unified nom tree before colmena runs, and for a local
      # deploy the new system is diffed against the running one with nvd.
      #
      # colmena has no "list matching nodes" command, and the tree must be built
      # before colmena builds, so the target set is resolved here purely to know
      # what to visualise. The deployment itself is entirely colmena's.
      #
      # Run from the repository root.

      flake="''${DEPLOY_FLAKE:-.}"

      if [ "$#" -eq 0 ]; then
        set -- apply-local --sudo
      fi

      match_on() {
        local on="$1" name="$2" tagstr="$3" rule pat t trimmed
        local -a rules tagarr
        IFS=',' read -ra rules <<< "$on"
        IFS=' ' read -ra tagarr <<< "$tagstr"
        for rule in "''${rules[@]}"; do
          read -r trimmed <<< "$rule"
          rule="$trimmed"
          [ -z "$rule" ] && continue
          if [[ "$rule" == @* ]]; then
            pat="''${rule#@}"
            for t in "''${tagarr[@]}"; do
              # shellcheck disable=SC2053
              [[ "$t" == $pat ]] && return 0
            done
          else
            # shellcheck disable=SC2053
            [[ "$name" == $rule ]] && return 0
          fi
        done
        return 1
      }

      buildable_rows() {
        nix eval --json "''${flake}#hosts" \
          --apply 'h: builtins.mapAttrs (n: v: { tags = v.tags or [ ]; class = v.class or "foreign"; }) h.hosts' \
          | jq -r 'to_entries[] | select(.value.class != "foreign")
                   | .key + "\t" + (([.value.class] + .value.tags) | join(" "))'
      }

      all_hosts() {
        local row
        while IFS= read -r row; do printf '%s\n' "''${row%%$'\t'*}"; done < <(buildable_rows)
      }

      # Hosts matching a colmena --on value. Matching mirrors colmena: comma-
      # separated rules, `@x` globs against tags (with class projected in), else
      # globs against the node name.
      resolve_on() {
        local on="$1" row name tags
        local -a rows
        mapfile -t rows < <(buildable_rows)
        for row in "''${rows[@]}"; do
          name="''${row%%$'\t'*}"
          tags="''${row#*$'\t'}"
          match_on "$on" "$name" "$tags" && printf '%s\n' "$name"
        done
      }

      toplevel_attr() {
        printf '%s#colmenaHive.toplevel.%s' "$flake" "$1"
      }

      case "''${1:-}" in
        apply|build)
          on=""
          args=("$@")
          for ((i = 0; i < ''${#args[@]}; i++)); do
            case "''${args[i]}" in
              --on) on="''${args[i + 1]:-}" ;;
              --on=*) on="''${args[i]#--on=}" ;;
            esac
          done
          # No --on means colmena builds every node, so pre-build them all.
          if [ -n "$on" ]; then
            mapfile -t selected < <(resolve_on "$on")
          else
            mapfile -t selected < <(all_hosts)
          fi
          if (( ''${#selected[@]} > 0 )); then
            attrs=()
            for h in "''${selected[@]}"; do attrs+=("$(toplevel_attr "$h")"); done
            echo "deploy: building ''${#selected[@]} host(s) as a unified tree: ''${selected[*]}" >&2
            nom build --no-link "''${attrs[@]}"
          fi
          ;;
        apply-local)
          host="$(uname -n)"
          echo "deploy: building '$host'..." >&2
          newtop="$(nom build --no-link --print-out-paths "$(toplevel_attr "$host")")"
          echo >&2
          if [ -e /run/current-system ]; then
            echo "deploy: changes for '$host' (vs current system):" >&2
            nvd diff /run/current-system "$newtop" || true
            echo >&2
          fi
          ;;
      esac

      exec colmena "$@"
    '';
  };

  # `deploy` mirrors colmena's CLI, so its completions are colmena's own
  # (clap-generated) with the command renamed.
  completions = runCommand "deploy-completions" { nativeBuildInputs = [ colmena ]; } ''
    install -d $out/share/fish/vendor_completions.d
    install -d $out/share/bash-completion/completions
    install -d $out/share/zsh/site-functions
    colmena gen-completions fish | sed 's/colmena/deploy/g' > $out/share/fish/vendor_completions.d/deploy.fish
    colmena gen-completions bash | sed 's/colmena/deploy/g' > $out/share/bash-completion/completions/deploy
    colmena gen-completions zsh  | sed 's/colmena/deploy/g' > $out/share/zsh/site-functions/_deploy
  '';
in
symlinkJoin {
  name = "deploy";
  paths = [
    deploy
    completions
  ];
  meta.mainProgram = "deploy";
}
