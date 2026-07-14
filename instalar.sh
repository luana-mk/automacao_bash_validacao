#!/bin/bash

#############################################
# Automação de Atualização Heimdall
#############################################

USUARIO_HOST="velsis@vpnvalive.velsis.com.br"

echo "========================================="
echo "Digite a porta do equipamento:"
read PORTA

echo "Digite a senha do sudo:"
read -s SENHA
echo "========================================="

read -s -p "Senha SSH: " SSH_PASS
echo

SERVICO="heimdall"
DESTINO_SCRIPT="/sistema/heimdall/scripts"
DESTINO_VPN="/etc/openvpn"
IP_TESTE="172.16.1.65"
LOG="/var/velsis/log/heimdall/Heimdall.log"

#procurar o arquivo .conf e .return (vpn e script)

DIR="$HOME/Downloads/automacao_validacao"

SCRIPT=$(find "$DIR" -maxdepth 1 -name "*.return" | head -n1)
VPN=$(find "$DIR" -maxdepth 1 -name "*.conf" | head -n1)

echo "========================================="
echo " Verificando arquivos..."
echo "========================================="

if [ -z "$SCRIPT" ]; then
    echo "ERRO: Nenhum arquivo .return encontrado em $DIR"
    exit 1
fi

if [ -z "$VPN" ]; then 
    echo "ERRO: Nenhum arquivo .conf encontrado em $DIR"
    exit 1
fi

VPN_NOME=$(basename "$VPN" .conf)

echo "Script encontrado: $(basename "$SCRIPT")"
echo "VPN encontrada: $(basename "$VPN")"

sshpass -p "$SSH_PASS" scp -P "$PORTA" "$SCRIPT" "$USUARIO_HOST:/home/velsis/"
sshpass -p "$SSH_PASS" scp -P "$PORTA" "$VPN" "$USUARIO_HOST:/home/velsis/"

sshpass -p "$SSH_PASS" ssh -tt -p "$PORTA" "$USUARIO_HOST" <<EOF 
set -e

#############################################

echo "Parando Heimdall..."
echo "$SENHA" | sudo -S systemctl stop "$SERVICO"

#############################################

echo "Movendo script..."
echo "$SENHA" | sudo -S mv "/home/velsis/$(basename "$SCRIPT")" "$DESTINO_SCRIPT"

#############################################

echo "Instalando OpenVpn"
echo "$SENHA" | sudo -S apt update
echo "$SENHA" | sudo -S apt install -y openvpn

#############################################

echo "Movendo VPN..."
echo "$SENHA" | sudo -S mv "/home/velsis/$(basename "$VPN")" "$DESTINO_VPN/"

#############################################

echo "Habilitando VPN..."
echo "$SENHA" | sudo -S systemctl enable openvpn@$VPN_NOME

#############################################

echo "Iniciando VPN..."
echo "$SENHA" | sudo -S systemctl start openvpn@$VPN_NOME
sleep 5

#############################################

echo "Testando comunicação..."

if ping -c 4 "$IP_TESTE" >/dev/null 2>&1
then 
    echo "VPN conectada!"
else
    echo
    echo "ERRO: Não foi possível alcançar $IP_TESTE"
    echo "Atualização interrompida."
    exit 1
fi

#############################################

echo "Reiniciando Heimdall..."
echo "$SENHA" | sudo -S systemctl restart "$SERVICO" 
echo "$SENHA" | sudo -S tail -f "$LOG"

EOF