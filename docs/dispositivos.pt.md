# Aparelhos

Estado de cada aparelho com que o Headless Lab foi usado ou portado. **Validado** = testado no
aparelho de verdade; **catálogo** = classificação feita a partir da lista de pacotes, ainda sem
teste no aparelho.

| Aparelho | Android / ROM | Estado |
|---|---|---|
| Galaxy A03 Core (SM-A032M) | Android 13 Go, One UI Core, Magisk, Termux | **Validado** (todas as ferramentas) |
| Galaxy J7 Prime (SM-G610M) | Android 8.1, Havoc OS (AOSP/Lineage), ARMv8l, root | **Catálogo** (135 pacotes classificados); `appctl` e `battery` aguardam teste real |

## Galaxy J7 Prime (Havoc OS, Android 8.1)

A ROM é AOSP puro: não há One UI nem Google. Por isso:

- o launcher é o **Pixel Launcher** (`com.google.android.apps.nexuslauncher`) e o teclado é o AOSP
  (`com.android.inputmethod.latin`); ambos são "perigo";
- os perfis `servidor-seguro` e `minimo` quase não encontram nada (eles miram Facebook, Google e
  Samsung); use o **`extras-seguros`**, que cobre AOSP, Lineage, Omni e Havoc;
- o `pm list packages -U` pode não existir no Android 8: o `appctl` cai para `pm list packages`;
- a temperatura da bateria vem de várias fontes (dumpsys, sysfs, Termux:API); veja
  [`battery`](ferramentas/battery.md).

Para ajudar a validar o seu modelo, rode o [`hl-diag`](ferramentas/hl-diag.md) e abra um
[relato de aparelho](https://github.com/C4-Labs/headless-lab/issues/new/choose).
