{ config, pkgs, ... }:{

  programs.firefox = {
    enable = true;

    configPath = "${config.xdg.configHome}/mozilla/firefox";

    profiles = {
      personal = {
        id = 0;
        name = "default";
        isDefault = true;

        search = {
          default = "ddg";
          force = true;
          order = [ "ddg" "google" ];
        };

        settings = let
          newTab = let
            activityStream = "browser.newtabpage.activity-stream";
          in {
            "${activityStream}.feeds.topsites" = true;
            "${activityStream}.feeds.section.highlights" = true;
            "${activityStream}.feeds.section.topstories" = false;
            "${activityStream}.showSearch" = true;
            "${activityStream}.showSponsoredTopSites" = false;
            "${activityStream}.showSponsored" = false;
          };

          searchBar = {
            "browser.urlbar.suggest.quicksuggest.sponsored" = false;
            "browser.urlbar.suggest.quicksuggest.nonsponsored" = false;
          };

          telemetry = {
            "browser.newtabpage.activity-stream.telemetry" = false;
            "browser.newtabpage.activity-stream.feeds.telemetry" = false;
            "toolkit.telemetry.reportingpolicy.firstRun" = false;
            "toolkit.telemetry.unified" = false;
            "toolkit.telemetry.archive.enabled" = false;
            "toolkit.telemetry.updatePing.enabled" = false;
            "toolkit.telemetry.shutdownPingSender.enabled" = false;
            "toolkit.telemetry.newProfilePing.enabled" = false;
            "toolkit.telemetry.bhrPing.enabled" = false;
            "toolkit.telemetry.firstShutdownPing.enabled" = false;
            "datareporting.healthreport.uploadEnabled" = false;
            "datareporting.policy.dataSubmissionEnabled" = false;
            "app.shield.optoutstudies.enabled" = false;
          };

          https = {
            "dom.security.https_only_mode" = true;
            "dom.security.https_only_mode_ever_enabled" = true;
          };

          general_settings = {
            "browser.aboutConfig.showWarning" = false;
            "browser.shell.checkDefaultBrowser" = false;
            "browser.urlbar.showSearchSuggestionsFirst" = false;
            "extensions.htmlaboutaddons.inline-options.enabled" = false;
            "extensions.htmlaboutaddons.recommendations.enabled" = false;
            "browser.fullscreen.autohide" = false;
          };

          passwords = {
            "signon.rememberSignons" = false;
            "signon.autofillForms" = false;
            "signon.generation.enabled" = false;
            "signon.management.page.breach-alerts.enabled" = false;
          };

          downloads = {
            "browser.download.useDownloadDir" = true;
          };
        in
          general_settings // https // newTab // searchBar // telemetry // passwords // downloads;
      };
    };
  };
}
