from bitcoinrpc.authproxy import AuthServiceProxy

btc = AuthServiceProxy("http://btc:39541dea58044020@127.0.0.1:8332")

def getbtcheader(height):
    return bytes.fromhex(btc.getblock(btc.getblockhash(height), 0))[:80]

with open('btc_headers.txt', 'w') as f:
    for i in range(0, 821000):
        if i % 1000 == 0:
            print(i)
        header = btc.getblock(btc.getblockhash(i), 0)
        print(i, header[:160], file=f)
