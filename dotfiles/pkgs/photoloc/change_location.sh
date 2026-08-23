if [ $# -lt 2 ]; then
    echo "Usage: photoloc <location_delimited_by_underscores> <file1> [<file2> ...]"
    exit 1
fi

city=$1
shift
files=("$@")
coordinates=$(curl -s "https://nominatim.openstreetmap.org/search?format=json&q=${city}" | jq -r '.[0] | .lat, .lon')
IFS=$'\n' read -r -d '' latitude longitude <<< "$coordinates"

if [ "$latitude" = "null" ]; then
    echo "Location not found, try wording it differently"
    exit 1
fi

# Determine the latitude reference
if (( $(echo "$latitude >= 0" | bc -l) )); then
    latitude_ref="N"
else
    latitude_ref="S"
fi

# Determine the longitude reference
if (( $(echo "$longitude >= 0" | bc -l) )); then
    longitude_ref="E"
else
    longitude_ref="W"
fi

# Set latitude and longitude to their absolute values
latitude=$(echo "$latitude" | awk '{print ($1 < 0) ? -$1 : $1}')
longitude=$(echo "$longitude" | awk '{print ($1 < 0) ? -$1 : $1}')

echo "Changing to $latitude $latitude_ref, $longitude $longitude_ref"

for file in "${filenames[@]}"; do
    exiftool -P -overwrite_original -GPSLatitude="$latitude" -GPSLongitude="$longitude" -GPSLatitudeRef="$latitude_ref" -GPSLongitudeRef="$longitude_ref" "$file"
    find "$file" -print | while read filename; do
        touch -d "$(date -R -r "$filename") + 1 seconds" "$filename"
    done
done
