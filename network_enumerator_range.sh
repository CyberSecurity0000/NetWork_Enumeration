```bash
#!/bin/bash

# Encerramento (Se o usuário apertar CTRL+C, o script encerra com código 1)
trap "exit 1" INT

file="discovered_hosts.txt"


# Função de apresentação (banner na tela)
function apres()
{
	clear
	echo -e "\033[01;34m"
	echo "
  _____      _               _____                      _ _          ___   ___   ___   ___  
 / ____|    | |             / ____|                    (_) |        / _ \ / _ \ / _ \ / _ \ 
| |    _   _| |__   ___ _ _| (___   ___  ___ _   _ _ __ _| |_ _   _| | | | | | | | | | | | |
| |   | | | | '_ \ / _ \ '__\___ \ / _ \/ __| | | | '__| | __| | | | | | | | | | | | | | | |
| |___| |_| | |_) |  __/ |  ____) |  __/ (__| |_| | |  | | |_| |_| | |_| | |_| | |_| | |_| |
 \_____\__, |_.__/ \___|_| |_____/ \___|\___|\__,_|_|  |_|\__|\__, |\___/ \___/ \___/ \___/ 
        __/ |                                                  __/ |                        
       |___/                                                  |___/                 

      Network Enumerator "

	echo -e "\033[00;00m"
}


function discover()
{
	host "$domain" | grep -i "has address" | cut -d " " -f 4 >> "$host_name/temp.txt" 2>/dev/null

	sort -u "$host_name/temp.txt" > "$host_name/$file" 2>/dev/null
}


function network_range()
{
	discover

	if [ -e "$host_name/$domain.txt" ]
	then
		echo "Arquivo existente !"

	else
		# Identificar a faixa de rede para o(s) endereço(s) IP especificado(s)
		while read -r team
		do
			netrange1=$(whois "$team" | grep "NetRange")
			netrange2=$(whois "$team" | grep "CIDR")

			echo -e "$netrange1\n$netrange2\n" | tee -a "$host_name/$domain.txt"

		done < "$host_name/$file"
	fi

	rm -f "$host_name/temp.txt"

	echo ""
	read -p "<< PRESS ENTER >>"
}


function ping_host()
{
	total=0
	live=0
	down=0

	# Limpar resultado anterior
	> "$host_name/live_hosts.txt"

	if [[ -e "$host_name/$domain.txt" ]]
	then

		if [ ! -e "$host_name/lista_total_ip.txt" ]
		then
			# Montagem de Range
			grep -i "CIDR" "$host_name/$domain.txt" | awk '{print $2}' > "$host_name/lista_range.txt"

			# Montagem da lista de IPs
			while read -r team
			do
				prips "$team" | tee -a "$host_name/lista_total_ip.txt"

			done < "$host_name/lista_range.txt"
		fi

		if [ -e "$host_name/lista_total_ip.txt" ]
		then
			while read -r team
			do
				ping -c 2 -W 2 "$team" > /dev/null 2>&1

				if [ $? -eq 0 ]
				then
					echo "# Host: $team (ativo)"
					echo "$team" | tee -a "$host_name/live_hosts.txt"
					((live++))

				else
					echo "# Host: $team (down)"
					((down++))
				fi

				((total++))

			done < "$host_name/lista_total_ip.txt"

			(
				echo -e "------------------------"
				echo -e "# Hosts Live: $live"
				echo -e "# Hosts Down: $down"
				echo -e "# Hosts totais: $total"
				echo -e "------------------------"
				echo

			) | tee "$host_name/report_$domain.txt"
		fi

	else
		echo -e "\n\033[01;31m* Arquivo dos hosts descobertos inexistente ! - Fazer passo 1\033[00;00m\n"
	fi

	read -p "<< ENTER >>"
}


function menu()
{
	# Apresentacao
	apres

	# Menu
	echo -e "Opções adicionais disponíveis:\n"
	echo -e "\033[01;32m\t1) Identificar a faixa de rede correspondente ao domínio alvo\033[00;00m"
	echo -e "\033[01;35m\t2) Fazer ping nos hosts descobertos.\033[00;00m"
	echo -e "\033[01;36m\t3) Realizar todas as verificações.\033[00;00m"
	echo -e "\033[01;37m\t4) Sair.\033[00;00m\n"

	# Entrada de dados
	read -p "# Opc.: " opc

	case $opc in

	1) network_range ;;
	2) ping_host ;;
	3) network_range && ping_host ;;
	4) exit 0 ;;
	*) echo -e "\n* Opção inválida!"; read -p "<< ENTER >>" ;;

	esac
}


# Proteção
if [ $# -eq 0 ]
then
	apres
	echo -e "\033[01;33m# Usage: $0 <domain>\033[00;00m"
	exit 1

else
	# Capturar variável passada pela linha de comando
	domain="$1"

	host_name=$(echo "$domain" | cut -d "." -f 1,2)

	# Verificar se a pasta já existe
	if [ -e "$host_name" ]
	then
		apres
		echo "* Deseja deletar pasta anterior ?"
		echo " [1] Sim"
		echo " [2] Nao"
		read -p "Opc: " opc

		case $opc in

		1)
			rm -rf "$host_name"
			mkdir -p "$host_name"
			;;

		2)
			echo "Nao deletado !"
			;;

		*)
			echo "Invalido !"
			;;

		esac
	else
		mkdir -p "$host_name"
	fi

	while true
	do
		menu
	done
fi
```

