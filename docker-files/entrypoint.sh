#!/usr/bin/env bash
set -exu

# Do not allow container to be started as non-root user
if (( "$(id -u)" != 0 )); then
    echo "You must run the container as root. To specify a custom user,"
    echo "use the QUAKE_UID and QUAKE_GID environment variables"
    exit 1
fi

 # Create the group for the server process
[[ -n "$QUAKE_GID" ]] && GID_OPTION="--gid $QUAKE_GID"
groupadd quake --force ${GID_OPTION-}

# Create the user for the server process
[[ -n "$QUAKE_UID" ]] && UID_OPTION="--uid $QUAKE_UID"
useradd ranger --create-home ${UID_OPTION-} \
    --shell /sbin/nologin \
    --group quake \
    || true # Do not fail if user already exists

# Add ownership to quake home to allow creation of logs and files
# changing ownership on id1 and configs is not required
chown ranger:quake /home/ranger/.quake

# Start the quake-server process with local user & group
exec gosu ranger:quake quake-server -host "$@"
