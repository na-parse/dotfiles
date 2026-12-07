# host/murakumo/alias.sh: macOS workstation

alias wanipstatus='curl -sS https://modem-mgr.azure.unit03.net/status'

# cdcode: cd into Code/ on my mount of the azure-data share, mounting it first
# if needed. The mount point is looked up, not assumed: another user may own
# /Volumes/azure-data, pushing mine to /Volumes/azure-data-1
_AZURE_DATA_HOST=glassfille.azure.unit03.net
_AZURE_DATA_SHARE=azure-data

# Print my mount point of the share. Matches the server by short name, so a
# mount made by FQDN, short name or Finder (glassfille._smb._tcp.local) counts
_azure_data_mountpoint() {
    local line lc host="${_AZURE_DATA_HOST%%.*}" share="/${_AZURE_DATA_SHARE} on "
    host=${host,,}; share=${share,,}
    while IFS= read -r line; do
        # //[user@]server/share on /Volumes/name (smbfs, ..., mounted by user)
        [[ $line == *"mounted by ${USER})" ]] || continue
        lc=${line,,}; lc=${lc#//}; lc=${lc#*@}
        [[ $lc == "$host$share"* || $lc == "$host."*"$share"* ]] || continue
        line=${line#* on }
        printf '%s\n' "${line% (smbfs*}"
        return 0
    done < <(mount -t smbfs)
    return 1
}

cdcode() {
    local mnt url="smb://${_AZURE_DATA_HOST}/${_AZURE_DATA_SHARE}"
    if ! mnt=$(_azure_data_mountpoint); then
        echo "Mounting ${url} ..."
        # Finder's mounter: Keychain credentials, picks a free /Volumes/ name
        osascript -e "mount volume \"${url}\"" >/dev/null ||
            { echo "cdcode: mount failed" >&2; return 1; }
        mnt=$(_azure_data_mountpoint) ||
            { echo "cdcode: mounted, but not found in mount -t smbfs" >&2; return 1; }
    fi
    cd "${mnt}/Code/"
}
