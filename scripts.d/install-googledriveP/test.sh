1+  #!/bin/bash                                                                                                    
     2+                                                                                                                 
     3+  # ==================================================================================================           
     4+  # VARIABLE SPACE                                                                                               
     5+  # ==================================================================================================           
     6+                                                                                                                 
     7+  NAME_DRIVE_RCLONE=GoogleDriveP                                                                                 
     8+  NAME_DRIVE_FOLDER=GoogleDriveP                                                                                 
     9+  MOUNT_PATH_DRIVE="$HOME/$NAME_DRIVE_FOLDER"                                                                    
    10+                                                                                                                 
    11+  NAME_SCRIPT_DRIVE="rc-$NAME_DRIVE_RCLONE"                                                                      
    12+  SCRIPT_PATH_DRIVE="/usr/local/bin/$NAME_SCRIPT_DRIVE"                                                          
    13+                                                                                                                 
    14+  NAME_SERVICE_RCLONE_DRIVE="$NAME_SCRIPT_DRIVE.service"                                                         
    15+  SERVICE_PATH_RCLONE_DRIVE="/etc/systemd/system/$NAME_SERVICE_RCLONE_DRIVE"                                     
    16+                                                                                                                 
    17+  NAME_LOG_RCLONE_DRIVE="$NAME_SCRIPT_DRIVE.log"                                                                 
    18+  PATH_LOG_RCLONE_DRIVE="/var/log/$NAME_LOG_RCLONE_DRIVE"                                                        
    19+                                                                                                                 
    20+  USER_NAME="$USER"                                                                                              
    21+                                                                                                                 
    22+  # Colores de formato                                                                                           
    23+  FMT_RESET=$(tput sgr0)                                                                                         
    24+  FMT_BOLD=$(tput bold)                                                                                          
    25+  FMT_RED=$(tput setaf 1)                                                                                        
    26+  FMT_GREEN=$(tput setaf 2)                                                                                      
    27+  FMT_YELLOW=$(tput setaf 3)                                                                                     
    28+  FMT_BLUE=$(tput setaf 4)                                                                                       
    29+  FMT_PURPLE=$(tput setaf 5)                                                                                     
    30+                                                                                                                 
    31+                                                                                                                 
    32+  # ==================================================================================================           
    33+  # FUNCTION SPACE                                                                                               
    34+  # ==================================================================================================           
    35+                                                                                                                 
    36+  # Crea el script de montaje con todos los flags de estabilidad necesarios para escritorio                      
    37+  create_script_drive(){                                                                                         
    38+      FILE_PATH="$1"                                                                                             
    39+      if [ ! -f "$FILE_PATH" ]; then                                                                             
    40+          printf "${FMT_BLUE}Creando el script %s ya que no existe.${FMT_RESET}\n" "$FILE_PATH"                  
    41+          sudo tee "$FILE_PATH" > /dev/null << EOF                                                               
    42+  #!/bin/bash                                                                                                    
    43+  # Script de montaje para ${NAME_DRIVE_RCLONE}                                                                  
    44+  # Generado por setup.sh                                                                                        
    45+                                                                                                                 
    46+  LOGFILE="${PATH_LOG_RCLONE_DRIVE}"                                                                             
    47+  MOUNT_POINT="\${HOME}/${NAME_DRIVE_FOLDER}"                                                                    
    48+                                                                                                                 
    49+  /usr/bin/rclone mount "${NAME_DRIVE_RCLONE}": "\${MOUNT_POINT}" \\                                             
    50+      --vfs-cache-mode full \\                                                                                   
    51+      --vfs-cache-max-size 500M \\                                                                               
    52+      --vfs-cache-max-age 24h \\                                                                                 
    53+      --dir-cache-time 72h \\                                                                                    
    54+      --attr-timeout 1s \\                                                                                       
    55+      --poll-interval 30s \\                                                                                     
    56+      --vfs-read-ahead 128M \\                                                                                   
    57+      --transfers 4 \\                                                                                           
    58+      --log-level ERROR \\                                                                                       
    59+      --log-file "\${LOGFILE}" \\                                                                                
    60+      --daemon                                                                                                   
    61+  EOF                                                                                                            
    62+          sudo chmod +x "$FILE_PATH"                                                                             
    63+          printf "${FMT_GREEN}Script creado: %s${FMT_RESET}\n" "$FILE_PATH"                                      
    64+      else                                                                                                       
    65+          printf "${FMT_BLUE}El script ya existe: %s${FMT_RESET}\n" "$FILE_PATH"                                 
    66+      fi                                                                                                         
    67+  }                                                                                                              
    68+                                                                                                                 
    69+  # Crea el servicio systemd con Type=simple y dependencia de red correcta                                       
    70+  create_service_drive(){                                                                                        
    71+      FILE_SERVICE="$1"                                                                                          
    72+      if [ ! -f "$FILE_SERVICE" ]; then                                                                          
    73+          printf "${FMT_BLUE}Creando el servicio %s ya que no existe.${FMT_RESET}\n" "$FILE_SERVICE"             
    74+          sudo tee "$FILE_SERVICE" > /dev/null << EOF                                                            
    75+  [Unit]                                                                                                         
    76+  Description=Mount ${NAME_DRIVE_RCLONE} with rclone                                                             
    77+  After=network-online.target                                                                                    
    78+  Wants=network-online.target                                                                                    
    79+                                                                                                                 
    80+  [Service]                                                                                                      
    81+  Type=forking                                                                                                   
    82+  ExecStart=${SCRIPT_PATH_DRIVE}                                                                                 
    83+  ExecStop=/usr/bin/fusermount3 -u ${MOUNT_PATH_DRIVE}                                                           
    84+  Restart=on-failure                                                                                             
    85+  RestartSec=5s                                                                                                  
    86+  User=${USER_NAME}                                                                                              
    87+  Environment="HOME=/home/${USER_NAME}"                                                                          
    88+                                                                                                                 
    89+  [Install]                                                                                                      
    90+  WantedBy=multi-user.target                                                                                     
    91+  EOF                                                                                                            
    92+          printf "${FMT_GREEN}Servicio creado: %s${FMT_RESET}\n" "$FILE_SERVICE"                                 
    93+      else                                                                                                       
    94+          printf "${FMT_BLUE}El servicio ya existe: %s${FMT_RESET}\n" "$FILE_SERVICE"                            
    95+      fi                                                                                                         
    96+  }                                                                                                              
    97+                                                                                                                 
    98+  # Crea el archivo de log con permisos correctos                                                                
    99+  create_log_drive(){                                                                                            
   100+      if [ ! -f "$PATH_LOG_RCLONE_DRIVE" ]; then                                                                 
   101+          sudo touch "$PATH_LOG_RCLONE_DRIVE"                                                                    
   102+          sudo chown "$USER_NAME":"$USER_NAME" "$PATH_LOG_RCLONE_DRIVE"                                          
   103+          sudo chmod 664 "$PATH_LOG_RCLONE_DRIVE"                                                                
   104+          printf "${FMT_GREEN}Archivo de log creado: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"                  
   105+      else                                                                                                       
   106+          printf "${FMT_BLUE}El archivo de log ya existe: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"             
   107+      fi                                                                                                         
   108+  }                                                                                                              
   109+                                                                                                                 
   110+  unmount_drive(){                                                                                               
   111+      if pgrep -f "rclone.*${NAME_DRIVE_RCLONE}" > /dev/null; then                                               
   112+          pkill -f "rclone.*${NAME_DRIVE_RCLONE}"                                                                
   113+          sleep 1                                                                                                
   114+          printf "${FMT_YELLOW}Proceso rclone terminado.${FMT_RESET}\n"                                          
   115+      fi                                                                                                         
   116+                                                                                                                 
   117+      if mountpoint -q "$MOUNT_PATH_DRIVE"; then                                                                 
   118+          fusermount3 -u "$MOUNT_PATH_DRIVE" 2>/dev/null || fusermount -u "$MOUNT_PATH_DRIVE"                    
   119+          if [ $? -eq 0 ]; then                                                                                  
   120+              printf "${FMT_GREEN}Drive desmontado: %s${FMT_RESET}\n" "$MOUNT_PATH_DRIVE"                        
   121+          else                                                                                                   
   122+              printf "${FMT_RED}Error al desmontar. Intentando forzar...${FMT_RESET}\n"                          
   123+              fusermount3 -uz "$MOUNT_PATH_DRIVE" 2>/dev/null || fusermount -uz "$MOUNT_PATH_DRIVE"              
   124+          fi                                                                                                     
   125+      else                                                                                                       
   126+          printf "${FMT_YELLOW}El drive no está montado: %s${FMT_RESET}\n" "$MOUNT_PATH_DRIVE"                   
   127+      fi                                                                                                         
   128+  }                                                                                                              
   129+                                                                                                                 
   130+  # Habilita y arranca el servicio después de instalarlo                                                         
   131+  enable_service_drive(){                                                                                        
   132+      if [ -f "$SERVICE_PATH_RCLONE_DRIVE" ]; then                                                               
   133+          sudo systemctl daemon-reload                                                                           
   134+          sudo systemctl enable "$NAME_SERVICE_RCLONE_DRIVE"                                                     
   135+          sudo systemctl start "$NAME_SERVICE_RCLONE_DRIVE"                                                      
   136+          sleep 2                                                                                                
   137+          if systemctl is-active --quiet "$NAME_SERVICE_RCLONE_DRIVE"; then                                      
   138+              printf "${FMT_GREEN}Servicio activo y habilitado.${FMT_RESET}\n"                                   
   139+          else                                                                                                   
   140+              printf "${FMT_RED}El servicio no arrancó. Revisa el log: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"
   141+              sudo systemctl status "$NAME_SERVICE_RCLONE_DRIVE" --no-pager                                      
   142+          fi                                                                                                     
   143+      else                                                                                                       
   144+          printf "${FMT_RED}El servicio no existe. Créalo primero.${FMT_RESET}\n"                                
   145+      fi                                                                                                         
   146+  }                                                                                                              
   147+                                                                                                                 
   148+  delete_service_drive(){                                                                                        
   149+      if systemctl is-active --quiet "$NAME_SERVICE_RCLONE_DRIVE" 2>/dev/null; then                              
   150+          sudo systemctl stop "$NAME_SERVICE_RCLONE_DRIVE"                                                       
   151+      fi                                                                                                         
   152+      sudo systemctl disable "$NAME_SERVICE_RCLONE_DRIVE" 2>/dev/null                                            
   153+      if [ -f "$SERVICE_PATH_RCLONE_DRIVE" ]; then                                                               
   154+          sudo rm -f "$SERVICE_PATH_RCLONE_DRIVE"                                                                
   155+          sudo systemctl daemon-reload                                                                           
   156+          printf "${FMT_GREEN}Servicio eliminado: %s${FMT_RESET}\n" "$SERVICE_PATH_RCLONE_DRIVE"                 
   157+      else                                                                                                       
   158+          printf "${FMT_RED}El servicio no existe: %s${FMT_RESET}\n" "$SERVICE_PATH_RCLONE_DRIVE"                
   159+      fi                                                                                                         
   160+  }                                                                                                              
   161+                                                                                                                 
   162+  delete_script_drive(){                                                                                         
   163+      if [ -f "$SCRIPT_PATH_DRIVE" ]; then                                                                       
   164+          sudo rm -f "$SCRIPT_PATH_DRIVE"                                                                        
   165+          printf "${FMT_GREEN}Script eliminado: %s${FMT_RESET}\n" "$SCRIPT_PATH_DRIVE"                           
   166+      else                                                                                                       
   167+          printf "${FMT_RED}El script no existe: %s${FMT_RESET}\n" "$SCRIPT_PATH_DRIVE"                          
   168+      fi                                                                                                         
   169+  }                                                                                                              
   170+                                                                                                                 
   171+  delete_log_drive(){                                                                                            
   172+      if [ -f "$PATH_LOG_RCLONE_DRIVE" ]; then                                                                   
   173+          sudo rm -f "$PATH_LOG_RCLONE_DRIVE"                                                                    
   174+          printf "${FMT_GREEN}Log eliminado: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"                          
   175+      else                                                                                                       
   176+          printf "${FMT_RED}El log no existe: %s${FMT_RESET}\n" "$PATH_LOG_RCLONE_DRIVE"                         
   177+      fi                                                                                                         
   178+  }                                                                                                              
   179+                                                                                                                 
   180+  verify_folder_drive(){                                                                                         
   181+      DIR_PATH="$1"                                                                                              
   182+      if [ -d "$DIR_PATH" ]; then                                                                                
   183+          printf "${FMT_BLUE}El directorio ya existe: %s${FMT_RESET}\n" "$DIR_PATH"                              
   184+      else                                                                                                       
   185+          printf "${FMT_RED}El directorio %s no existe.${FMT_RESET}\n" "$DIR_PATH"                               
   186+          printf "${FMT_YELLOW}¿Deseas crearlo? (Y/N): ${FMT_RESET}"                                             
   187+          read -r respuesta                                                                                      
   188+          if [ "$respuesta" = "y" ] || [ "$respuesta" = "Y" ]; then                                              
   189+              mkdir -p "$DIR_PATH"                                                                               
   190+              printf "${FMT_GREEN}El directorio %s ha sido creado.${FMT_RESET}\n" "$DIR_PATH"                    
   191+          else                                                                                                   
   192+              printf "${FMT_RED}El directorio %s no se ha creado.${FMT_RESET}\n" "$DIR_PATH"                     
   193+          fi                                                                                                     
   194+      fi                                                                                                         
   195+  }                                                                                                              
   196+                                                                                                                 
   197+  delete_folder_drive(){                                                                                         
   198+      unmount_drive                                                                                              
   199+      if [ -d "$MOUNT_PATH_DRIVE" ]; then                                                                        
   200+          sudo rm -rf "$MOUNT_PATH_DRIVE"                                                                        
   201+          printf "${FMT_GREEN}Directorio eliminado: %s${FMT_RESET}\n" "$MOUNT_PATH_DRIVE"                        
   202+      else                                                                                                       
   203+          printf "${FMT_RED}El directorio no existe: %s${FMT_RESET}\n" "$MOUNT_PATH_DRIVE"                       
   204+      fi                                                                                                         
   205+  }                                                                                                              
   206+                                                                                                                 
   207+                                                                                                                 
   208+  # ==================================================================================================           
   209+  # MENU SPACE                                                                                                   
   210+  # ==================================================================================================           
   211+                                                                                                                 
   212+  print_header(){                                                                                                
   213+      clear                                                                                                      
   214+      printf "\n"                                                                                                
   215+      printf "%s╔══════════════════════════════════════════════╗%s\n" "${FMT_BLUE}${FMT_BOLD}" "${FMT_RESET}"    
   216+      printf "%s║      rclone Google Drive Manager v2.0        ║%s\n" "${FMT_BLUE}${FMT_BOLD}" "${FMT_RESET}"    
   217+      printf "%s║      Drive: %-33s║%s\n" "${FMT_BLUE}${FMT_BOLD}" "${NAME_DRIVE_RCLONE}" "${FMT_RESET}"         
   218+      printf "%s╚══════════════════════════════════════════════╝%s\n" "${FMT_BLUE}${FMT_BOLD}" "${FMT_RESET}"    
   219+      printf "\n"                                                                                                
   220+  }                                                                                                              
   221+                                                                                                                 
   222+  print_status(){                                                                                                
   223+      local folder_status script_status service_status log_status mount_status active_status                     
   224+                                                                                                                 
   225+      [ -d "$MOUNT_PATH_DRIVE" ]           && folder_status="${FMT_GREEN}✔ existe${FMT_RESET}"    ||             
      folder_status="${FMT_RED}✘ no existe${FMT_RESET}"                                                                 
   226+      [ -f "$SCRIPT_PATH_DRIVE" ]          && script_status="${FMT_GREEN}✔ existe${FMT_RESET}"    ||             
      script_status="${FMT_RED}✘ no existe${FMT_RESET}"                                                                 
   227+      [ -f "$SERVICE_PATH_RCLONE_DRIVE" ]  && service_status="${FMT_GREEN}✔ existe${FMT_RESET}"   ||             
      service_status="${FMT_RED}✘ no existe${FMT_RESET}"                                                                
   228+      [ -f "$PATH_LOG_RCLONE_DRIVE" ]      && log_status="${FMT_GREEN}✔ existe${FMT_RESET}"       ||             
      log_status="${FMT_RED}✘ no existe${FMT_RESET}"                                                                    
   229+      mountpoint -q "$MOUNT_PATH_DRIVE"    && mount_status="${FMT_GREEN}✔ montado${FMT_RESET}"    ||             
      mount_status="${FMT_RED}✘ no montado${FMT_RESET}"                                                                 
   230+      systemctl is-active --quiet "$NAME_SERVICE_RCLONE_DRIVE" 2>/dev/null \                                     
   231+          && active_status="${FMT_GREEN}✔ activo${FMT_RESET}" || active_status="${FMT_RED}✘ inactivo${FMT_RESET}"
   232+                                                                                                                 
   233+      printf "%s  Estado actual:%s\n" "${FMT_YELLOW}${FMT_BOLD}" "${FMT_RESET}"                                  
   234+      printf "  %-22s %b\n" "Carpeta montaje:"   "$folder_status"                                                
   235+      printf "  %-22s %b\n" "Drive montado:"     "$mount_status"                                                 
   236+      printf "  %-22s %b\n" "Servicio systemd:"  "$active_status"                                                
   237+      printf "  %-22s %b\n" "Script:"            "$script_status"                                                
   238+      printf "  %-22s %b\n" "Archivo servicio:"  "$service_status"                                               
   239+      printf "  %-22s %b\n" "Log:"               "$log_status"                                                   
   240+      printf "\n"                                                                                                
   241+  }                                                                                                              
   242+                                                                                                                 
   243+  print_menu(){                                                                                                  
   244+      printf "%s  ── INSTALAR ──────────────────────────────%s\n" "${FMT_PURPLE}${FMT_BOLD}" "${FMT_RESET}"      
   245+      printf "  %s[1]%s Crear carpeta de montaje\n"          "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"            
   246+      printf "  %s[2]%s Crear log\n"                         "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"            
   247+      printf "  %s[3]%s Crear script de montaje\n"           "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"            
   248+      printf "  %s[4]%s Crear archivo de servicio\n"         "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"            
   249+      printf "  %s[5]%s Habilitar e iniciar servicio\n"      "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"            
   250+      printf "  %s[6]%s Instalar TODO (1+2+3+4+5)\n"         "${FMT_GREEN}${FMT_BOLD}" "${FMT_RESET}"            
   251+      printf "\n"                                                                                                
   252+      printf "%s  ── ELIMINAR ──────────────────────────────%s\n" "${FMT_PURPLE}${FMT_BOLD}" "${FMT_RESET}"      
   253+      printf "  %s[7]%s Eliminar carpeta de montaje\n"       "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"              
   254+      printf "  %s[8]%s Eliminar log\n"                      "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"              
   255+      printf "  %s[9]%s Eliminar script\n"                   "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"              
   256+      printf "  %s[10]%s Eliminar servicio\n"                "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"              
   257+      printf "  %s[11]%s Eliminar TODO (7+8+9+10)\n"         "${FMT_RED}${FMT_BOLD}" "${FMT_RESET}"              
   258+      printf "\n"                                                                                                
   259+      printf "%s  ── OTROS ─────────────────────────────────%s\n" "${FMT_PURPLE}${FMT_BOLD}" "${FMT_RESET}"      
   260+      printf "  %s[12]%s Ver log en vivo\n"                  "${FMT_YELLOW}${FMT_BOLD}" "${FMT_RESET}"           
   261+      printf "  %s[13]%s Desmontar drive\n"                  "${FMT_YELLOW}${FMT_BOLD}" "${FMT_RESET}"           
   262+      printf "  %s[0]%s  Salir\n"                            "${FMT_BOLD}" "${FMT_RESET}"                        
   263+      printf "\n"                                                                                                
   264+      printf "%s  Elige una opción: %s" "${FMT_YELLOW}${FMT_BOLD}" "${FMT_RESET}"                                
   265+  }                                                                                                              
   266+                                                                                                                 
   267+  menu(){                                                                                                        
   268+      while true; do                                                                                             
   269+          print_header                                                                                           
   270+          print_status                                                                                           
   271+          print_menu                                                                                             
   272+          read -r opcion                                                                                         
   273+          printf "\n"                                                     