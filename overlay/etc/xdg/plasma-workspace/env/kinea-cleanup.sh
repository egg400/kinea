# Sourced by startplasma in EVERY Plasma session (stock and Kinea), before it
# syncs its environment with the systemd user manager.
#
# The Kinea session exports QT_PLUGIN_PATH, QML_IMPORT_PATH and KINEA_* into the
# systemd user manager. If that manager outlives the session (an SSH login,
# lingering), the next session would otherwise inherit them, because
# startplasma imports the manager's environment. Remove them here unless this
# session is the Kinea session with the overlay switched on.

if [ "${KINEA_OVERLAY:-}" != "on" ]; then
    _kinea_env=$(systemctl --user show-environment 2>/dev/null) || _kinea_env=""
    _kinea_unset=""
    case "$_kinea_env" in
        *"QT_PLUGIN_PATH=/opt/kinea/"*) _kinea_unset="QT_PLUGIN_PATH" ;;
    esac
    case "$_kinea_env" in
        *"QML_IMPORT_PATH=/opt/kinea/"*) _kinea_unset="$_kinea_unset QML_IMPORT_PATH" ;;
    esac
    case "$_kinea_env" in
        *"KINEA_"*)
            for _kinea_var in KINEA_SESSION KINEA_OVERLAY KINEA_GUARD_REASON; do
                case "$_kinea_env" in
                    *"$_kinea_var="*) _kinea_unset="$_kinea_unset $_kinea_var" ;;
                esac
            done
            ;;
    esac
    # In a Kinea session with the guard switched off, startplasma re-sets
    # this session's own KINEA_* values right after, so clearing is safe.
    if [ -n "$_kinea_unset" ]; then
        systemctl --user unset-environment $_kinea_unset 2>/dev/null &&
            logger -t kinea -- "cleanup: removed leftover $_kinea_unset from systemd user environment" 2>/dev/null
    fi
    unset _kinea_env _kinea_unset _kinea_var
fi
