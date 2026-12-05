#!/usr/bin/env python3
# Mini Muse — um assistente pessoal simples, em Python
# Criado para o Guilherme, inspirado no Muse.
# Para rodar: python3 mini_muse.py

import datetime

NOME = "Muse"
USUARIO = "Guilherme"

def responder(texto):
    t = texto.lower().strip()

    if t in ("oi", "olá", "ola", "hey", "bom dia", "boa tarde", "boa noite"):
        return f"Oi, {USUARIO}! Sou o Mini {NOME}, uma versão simples de mim. Como posso ajudar?"
    if "ajuda" in t or "o que você faz" in t or "o que voce faz" in t:
        return ("Posso: dizer a hora, anotar um lembrete, falar do bot trader, "
                "dar uma ideia de vídeo pro canal dark e conversar. "
                "Digite: hora, lembrete, bot, video, ou sair.")
    if "hora" in t:
        agora = datetime.datetime.now()
        return f"Agora são {agora.strftime('%H:%M')} do dia {agora.strftime('%d/%m/%Y')}."
    if "lembrete" in t:
        return "Anotado! Qual lembrete você quer? (nesta versão simples, me diga o texto e eu guardo na tela)"
    if "bot" in t or "trader" in t or "forex" in t:
        return ("Seu bot trader é o BotTrader_Muse.mq5, pra MetaTrader 5, forex, "
                "estratégia EMA 9/21 + RSI 14, no gráfico M15. "
                "Lembre-se: teste primeiro na conta demo, nunca com dinheiro de verdade sem testar.")
    if "video" in t or "vídeo" in t or "canal" in t or "dark" in t:
        return ("Ideia pro seu canal dark: 'A IA Acordou — E Nada Vai Ser Como Antes'. "
                "Você já tem o vídeo completo de 70 segundos, a narração e a thumbnail prontos.")
    if "quem é você" in t or "quem e voce" in t:
        return f"Eu sou o Mini {NOME}, um programinha feito pra te ajudar, inspirado no {NOME} de verdade."
    if t in ("sair", "tchau", "adeus"):
        return "SAIR"
    return "Hmm, não entendi. Digite 'ajuda' pra ver o que eu sei fazer."

def main():
    print(f"Olá, {USUARIO}! Eu sou o Mini {NOME}. Digite 'ajuda' pra começar, ou 'sair' pra fechar.")
    while True:
        try:
            texto = input("Você: ")
        except (EOFError, KeyboardInterrupt):
            print(f"\n{NOME}: Até mais, {USUARIO}!")
            break
        resposta = responder(texto)
        if resposta == "SAIR":
            print(f"{NOME}: Até mais, {USUARIO}!")
            break
        print(f"{NOME}: {resposta}")

if __name__ == "__main__":
    main()
