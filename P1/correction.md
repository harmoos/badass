#  P1

```bash
docker load -i correction-p1/p1-vloth-image.tar
```

## 2. Vérifier FRRouting sur le routeur

Dans la console de **`router-vloth-1`**, lance ces deux commandes.

```bash
vtysh -c 'show daemons'
vtysh -c 'show running-config'
```
