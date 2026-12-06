#!/bin/bash

# ==================================================================================================
# rclone Drive Manager v2.1 - Versión mejorada con soporte para stale mounts y systemd user
# ==================================================================================================

# ==================================================================================================
# CONFIGURACIÓN (modifica estas variables según el drive que quieras instalar)
# ==================================================================================================

NAME_DRIVE_RCLONE=GoogleDriveP    # Cambia a OneDriveP para el otro drive
NAME_DRIVE_FOLDER=GoogleDriveP    # Cambia a OneDriveP para el otro drive
MOUNT_PATH_DRIVE="$HOME/$NAME_DRIVE_FOLDER"

NAME_SCRIPT_DRIVE="rc-$NAME_DRIVE_RCLONE"
SCRIPT_PATH_DRIVE="/usr/local/bin/$NAME_SCRIPT_DRIVE"

# Usar servicios de usuario systemd (más limpio en Fedora/GNOME)
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"
NAME_SERVICE_RCLONE_DRIVE="$NAME_SCRIPT_DRIVE.service"
SERVICE_PATH_RCLONE_DRIVE="$SYSTEMD_USER_DIR/$NAME_SERVICE_RCLONE_DRIVE"

NAME_LOG_RCLONE_DRIVE="$NAME_SCRIPT_DRIVE.log"
PATH_LOG_RCLONE_DRIVE="$HOME/.local/share/rclone/$NAME_LOG_RCLONE_DRIVE"

USER_NAME="$USER"

# Colores
FMT_RESET=$(tput sgr0)
FMT_BOLD=$(tput bold)
FMT_RED=$(tput setaf 1)
FMT_GREEN=$(tput setaf 2)
FMT_YELLOW=$(tput setaf 3)
FMT_BLUE=$(tput setaf 4)
FMT_PURPLE=$(tput setaf 5)

# ==================================================================================================
# FUNCIONES DE CREACIÓN
# ==================================================================================================

create_script_drive(){
    FILE_PATH="$1"
    if [ ! -f "$FILE_PATH" ]; then
        printf "${FMT_BLUE}Creando el script %s${FMT_RESET}\n" "$FILE_PATH"
        
        # Crear directorio si no existe
        sudo mkdir -p "$(dirname "$FILE_PATH")"
        
        sudo tee "$FILE_PATH" > /dev/null << EOF
#!/bin/bash
# Script de montaje para ${NAME_DRIVE_RCLONE}
# Generado por rclone Drive Manager v2.1

LOGFILE="${PATH_LOG_RCLONE_DRIVE}"
MOUNT_POINT="\${HOME}/${NAME_DRIVE_FOLDER}"

# Crear directorio de log si no existe
mkdir -p "\$(dirname "\$LOGFILE")"

/usr/bin/rclone mount "${NAME_DRIVE_RCLONE}": "\${MOUNT_POINT}" \\
    --vfs-cache-mode full \\
    --vfs-cache-max-size 500M \\
    --vfs-cache-max-age 24h \\
    --dir-cache-time 72h \\
    --attr-timeout 1s \\
    --poll-interval 30s \\
    --vfs-read-ahead 128M \\
    --transfers 4 \\
    --log-level ERROR \\
    --log-file "\${LOGFILE}" \\
    --daemon
EOF
        sudo chmod +x "$FILE_PATH"
        printf "${FMT_GREEN}Script creado: %s${FMT_RESET}\n" "$FILE_PATH"
    else
        printf "${FMT_BLUE}El script ya existe: %s${FMT_RESET}\n" "$FILE_PATH"
    fi
}

create_service_drive(){
    FILE_SERVICE="$1"
    if [ ! -f "$FILE_SERVICE" ]; then
        printf "${FMT_BLUE}Creando el servicio %s${FMT_RESET}\n" "$FILE_SERVICE"
        
        # Crear directorio systemd user si no existe
        mkdir -p "$SYSTEMD_USER_DIR"
        
        tee "$FILE_SERVICE" > /dev/null << EOF
[Unit]
Description=Mount ${NAME_DRIVE_RCLONE} with rclone
After=network-online.target
Wants=network-online.target

[Service]
Type=forking
ExecStart=${SCRIPT_PATH_DRIVE}
ExecStop=/usr/bin/fusermount3 -u ${MOUNT_PATH_DRIVE}
Restart=on-failure
RestartSec=5s
Environment="HOME=/home/${USER_NAME}"

[Install]
WantedBy=default.target
EOF
        printf "${FMT_GREEN}Servicio creado: %s${FMT_RESET}\n" "$FILE_SERVICE"
    else
        printf "${FMT_BLUE}El servicio ya existe: %s${FMT_RESET}\n" "$FILE_SERVICE"
    fi
}

create_log_drive(){
    if [ ! -f "$PATH_LOG_RCLONE_DRIVE" ]; then
        mkdir -p "$(dirname "$PATH_LOG_RCLONE_DRIVE")"
        touch "$PATH_LOG_RCLONE_DRIVE"
        printf "${FMT_GREEN}Log creado: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"
    else
        printf "${FMT_BLUE}El log ya existe: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"
    fi
}

enable_service_drive(){
    if [ -f "$SERVICE_PATH_RCLONE_DRIVE" ]; then
        systemctl --user daemon-reload
        systemctl --user enable "$NAME_SERVICE_RCLONE_DRIVE"
        systemctl --user start "$NAME_SERVICE_RCLONE_DRIVE"
        sleep 2
        
        if systemctl --user is-active --quiet "$NAME_SERVICE_RCLONE_DRIVE"; then
            printf "${FMT_GREEN}Servicio activo y habilitado.${FMT_RESET}\n"
        else
            printf "${FMT_RED}El servicio no arrancó. Revisa: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"
            systemctl --user status "$NAME_SERVICE_RCLONE_DRIVE" --no-pager
        fi
    else
        printf "${FMT_RED}El servicio no existe. Créalo primero.${FMT_RESET}\n"
    fi
}

# ==================================================================================================
# FUNCIONES DE ELIMINACIÓN (con soporte para stale mounts)
# ==================================================================================================

unmount_drive(){
    # Intentar desmontar con múltiples métodos para manejar stale mounts
    
    # 1. Matar procesos rclone relacionados
    if pgrep -f "rclone.*${NAME_DRIVE_RCLONE}" > /dev/null; then
        pkill -TERM -f "rclone.*${NAME_DRIVE_RCLONE}"
        sleep 1
        pkill -KILL -f "rclone.*${NAME_DRIVE_RCLONE}" 2>/dev/null
        sleep 1
        printf "${FMT_YELLOW}Procesos rclone terminados.${FMT_RESET}\n"
    fi
    
    # 2. Verificar si está montado
    if mountpoint -q "$MOUNT_PATH_DRIVE" 2>/dev/null; then
        printf "${FMT_YELLOW}Desmontando ${MOUNT_PATH_DRIVE}...${FMT_RESET}\n"
        
        # Intento 1: fusermount3 normal
        fusermount3 -u "$MOUNT_PATH_DRIVE" 2>/dev/null && {
            printf "${FMT_GREEN}Drive desmontado (fusermount3).${FMT_RESET}\n"
            return 0
        }
        
        # Intento 2: fusermount normal
        fusermount -u "$MOUNT_PATH_DRIVE" 2>/dev/null && {
            printf "${FMT_GREEN}Drive desmontado (fusermount).${FMT_RESET}\n"
            return 0
        }
        
        # Intento 3: umount lazy (para stale mounts)
        sudo umount -l "$MOUNT_PATH_DRIVE" 2>/dev/null && {
            printf "${FMT_GREEN}Drive desmontado (umount lazy).${FMT_RESET}\n"
            return 0
        }
        
        # Intento 4: umount forzado
        sudo umount -f "$MOUNT_PATH_DRIVE" 2>/dev/null && {
            printf "${FMT_GREEN}Drive desmontado (umount force).${FMT_RESET}\n"
            return 0
        }
        
        printf "${FMT_RED}No se pudo desmontar. Puede ser un stale mount.${FMT_RESET}\n"
        return 1
    else
        printf "${FMT_YELLOW}El drive no está montado.${FMT_RESET}\n"
        return 0
    fi
}

delete_service_drive(){
    # Detener y deshabilitar servicio
    if systemctl --user is-active --quiet "$NAME_SERVICE_RCLONE_DRIVE" 2>/dev/null; then
        printf "${FMT_YELLOW}Deteniendo servicio...${FMT_RESET}\n"
        systemctl --user stop "$NAME_SERVICE_RCLONE_DRIVE"
    fi
    
    systemctl --user disable "$NAME_SERVICE_RCLONE_DRIVE" 2>/dev/null
    
    if [ -f "$SERVICE_PATH_RCLONE_DRIVE" ]; then
        rm -f "$SERVICE_PATH_RCLONE_DRIVE"
        systemctl --user daemon-reload
        printf "${FMT_GREEN}Servicio eliminado: %s${FMT_RESET}\n" "$SERVICE_PATH_RCLONE_DRIVE"
    else
        printf "${FMT_RED}El servicio no existe: %s${FMT_RESET}\n" "$SERVICE_PATH_RCLONE_DRIVE"
    fi
}

delete_script_drive(){
    if [ -f "$SCRIPT_PATH_DRIVE" ]; then
        sudo rm -f "$SCRIPT_PATH_DRIVE"
        printf "${FMT_GREEN}Script eliminado: %s${FMT_RESET}\n" "$SCRIPT_PATH_DRIVE"
    else
        printf "${FMT_RED}El script no existe: %s${FMT_RESET}\n" "$SCRIPT_PATH_DRIVE"
    fi
}

delete_log_drive(){
    if [ -f "$PATH_LOG_RCLONE_DRIVE" ]; then
        rm -f "$PATH_LOG_RCLONE_DRIVE"
        printf "${FMT_GREEN}Log eliminado: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"
    else
        printf "${FMT_RED}El log no existe: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"
    fi
}

delete_folder_drive(){
    unmount_drive
    if [ -d "$MOUNT_PATH_DRIVE" ]; then
        rm -rf "$MOUNT_PATH_DRIVE"
        printf "${FMT_GREEN}Directorio eliminado: %s${FMT_RESET}\n" "$MOUNT_PATH_DRIVE"
    else
        printf "${FMT_RED}El directorio no existe: %s${FMT_RESET}\n" "$MOUNT_PATH_DRIVE"
    fi
}

delete_all_drive(){
    printf "${FMT_YELLOW}Eliminando TODO relacionado con ${NAME_DRIVE_RCLONE}...${FMT_RESET}\n\n"
    delete_service_drive
    delete_script_drive
    delete_log_drive
    delete_folder_drive
    printf "\n${FMT_GREEN}Limpieza completa.${FMT_RESET}\n"
}

# ==================================================================================================
# MENÚ
# ==================================================================================================

print_header(){
    clear
    printf "\n"
    printf "%s╔══════════════════════════════════════════════╗%s\n" "${FMT_BLUE}${FMT_BOLD}" "${FMT_RESET}"
    printf "%s║      rclone Drive Manager v2.1               ║%s\n" "${FMT_BLUE}${FMT_BOLD}" "${FMT_RESET}"
    printf "%s║      Drive: %-33s║%s\n" "${FMT_BLUE}${FMT_BOLD}" "${NAME_DRIVE_RCLONE}" "${FMT_RESET}"
    printf "%s╚══════════════════════════════════════════════╝%s\n" "${FMT_BLUE}${FMT_BOLD}" "${FMT_RESET}"
    printf "\n"
}

print_status(){
    local folder_status script_status service_status log_status mount_status active_status

    [ -d "$MOUNT_PATH_DRIVE" ]           && folder_status="${FMT_GREEN}✔ existe${FMT_RESET}"    || folder_status="${FMT_RED}✘ no existe${FMT_RESET}"
    [ -f "$SCRIPT_PATH_DRIVE" ]          && script_status="${FMT_GREEN}✔ existe${FMT_RESET}"    || script_status="${FMT_RED}✘ no existe${FMT_RESET}"
    [ -f "$SERVICE_PATH_RCLONE_DRIVE" ]  && service_status="${FMT_GREEN}✔ existe${FMT_RESET}"   || service_status="${FMT_RED}✘ no existe${FMT_RESET}"
    [ -f "$PATH_LOG_RCLONE_DRIVE" ]      && log_status="${FMT_GREEN}✔ existe${FMT_RESET}"       || log_status="${FMT_RED}✘ no existe${FMT_RESET}"
    mountpoint -q "$MOUNT_PATH_DRIVE" 2>/dev/null && mount_status="${FMT_GREEN}✔ montado${FMT_RESET}" || mount_status="${FMT_RED}✘ no montado${FMT_RESET}"
    systemctl --user is-active --quiet "$NAME_SERVICE_RCLONE_DRIVE" 2>/dev/null \
        && active_status="${FMT_GREEN}✔ activo${FMT_RESET}" || active_status="${FMT_RED}✘ inactivo${FMT_RESET}"

    printf "%s  Estado actual:%s\n" "${FMT_YELLOW}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %-22s %b\n" "Carpeta montaje:"   "$folder_status"
    printf "  %-22s %b\n" "Drive montado:"     "$mount_status"
    printf "  %-22s %b\n" "Servicio systemd:"  "$active_status"
    printf "  %-22s %b\n" "Script:"            "$script_status"
    printf "  %-22s %b\n" "Archivo servicio:"  "$service_status"
    printf "  %-22s %b\n" "Log:"               "$log_status"
    printf "\n"
}

print_menu(){
    printf "%s  ── INSTALAR ──────────────────────────────%s\n" "${FMT_PURPLE}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[1]%s Crear carpeta de montaje\n"          "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[2]%s Crear log\n"                         "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[3]%s Crear script de montaje\n"           "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[4]%s Crear archivo de servicio\n"         "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[5]%s Habilitar e iniciar servicio\n"      "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[6]%s Instalar TODO (1+2+3+4+5)\n"         "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"
    printf "\n"
    printf "%s  ── ELIMINAR ──────────────────────────────%s\n" "${FMT_PURPLE}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[7]%s Desmontar drive\n"                   "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[8]%s Eliminar servicio (stop+disable+rm)\n" "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[9]%s Eliminar script\n"                   "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[10]%s Eliminar log\n"                     "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[11]%s Eliminar carpeta de montaje\n"      "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[12]%s Eliminar TODO (7+8+9+10+11)\n"      "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"
    printf "\n"
    printf "%s  ── OTROS ─────────────────────────────────%s\n" "${FMT_PURPLE}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[13]%s Ver log en vivo\n"                  "${FMT_YELLOW}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[14]%s Ver estado del servicio\n"          "${FMT_YELLOW}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[15]%s Ver procesos rclone\n"              "${FMT_YELLOW}${FMT_BOLD}" "${FMT_RESET}"
    printf "  %s[0]%s  Salir\n"                            "${FMT_BOLD}" "${FMT_RESET}"
    printf "\n"
    printf "%s  Elige una opción: %s" "${FMT_YELLOW}${FMT_BOLD}" "${FMT_RESET}"
}

menu(){
    while true; do
        print_header
        print_status
        print_menu
        read -r opcion
        printf "\n"
        case "$opcion" in
            1)  mkdir -p "$MOUNT_PATH_DRIVE" && printf "${FMT_GREEN}Carpeta creada${FMT_RESET}\n" ;;
            2)  create_log_drive ;;
            3)  create_script_drive "$SCRIPT_PATH_DRIVE" ;;
            4)  create_service_drive "$SERVICE_PATH_RCLONE_DRIVE" ;;
            5)  enable_service_drive ;;
            6)  mkdir -p "$MOUNT_PATH_DRIVE"
                create_log_drive
                create_script_drive "$SCRIPT_PATH_DRIVE"
                create_service_drive "$SERVICE_PATH_RCLONE_DRIVE"
                enable_service_drive ;;
            7)  unmount_drive ;;
            8)  delete_service_drive ;;
            9)  delete_script_drive ;;
            10) delete_log_drive ;;
            11) delete_folder_drive ;;
            12) delete_all_drive ;;
            13) tail -f "$PATH_LOG_RCLONE_DRIVE" ;;
            14) systemctl --user status "$NAME_SERVICE_RCLONE_DRIVE" --no-pager ;;
            15) ps aux | grep rclone | grep -v grep || printf "${FMT_YELLOW}No hay procesos rclone${FMT_RESET}\n" ;;
            0)  printf "${FMT_YELLOW}Saliendo...${FMT_RESET}\n\n"; break ;;
            *)  printf "${FMT_RED}Opción inválida.${FMT_RESET}\n" ;;
        esac
        printf "\n%s  Presiona Enter para continuar...%s" "${FMT_YELLOW}" "${FMT_RESET}"
        read -r
    done
}

# ==================================================================================================
# MAIN
# ==================================================================================================

# Verificar que rclone está instalado
if ! command -v rclone &> /dev/null; then
    printf "${FMT_RED}Error: rclone no está instalado.${FMT_RESET}\n"
    printf "${FMT_YELLOW}Instálalo con: sudo dnf install rclone${FMT_RESET}\n"
    exit 1
fi

# Verificar que fusermount3 está disponible
if ! command -v fusermount3 &> /dev/null; then
    printf "${FMT_YELLOW}Advertencia: fusermount3 no encontrado, usando fusermount${FMT_RESET}\n"
fi

menu