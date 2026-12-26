extends Node
## Alanların birbirine haber verdiği ortak sinyaller. Yeni sinyali buraya ekle, ekibe yaz.
## Kullanım: Olaylar.oyun_bitti.emit(true) ve Olaylar.oyun_bitti.connect(_oyun_bitince)

@warning_ignore_start("unused_signal")
signal oyun_basladi
signal oyun_bitti(kazandi: bool)

## Dünya -> çekirdek: bir anahtar alındı, nöbetçi oyuncuyu yakaladı, oyuncu çıkış kapısını kullandı.
signal anahtar_toplandi
signal yakalandi
signal cikisa_ulasildi

## Çekirdek -> arayüz: sayaçlar ve ekranda gösterilecek kısa yazı (boş metin yazıyı kaldırır).
signal anahtar_alindi(sayi: int)
signal sure_degisti(kalan: float)
signal ipucu(metin: String)
signal sirke_degisti(kalan: int, en_cok: int)

## Dünya -> hikâye: babaanne ile kızın bir sahnesi istenir (adlar hikaye/hikaye.gd içinde, her biri bir kez çalar).
signal replik(ad: String)

## Kilit açma mini oyunu. `kapi` isteyen düğümdür, sonuç aynı düğümle geri döner.
signal kilit_acma_istendi(kapi: Node, zorluk: int)
signal kilit_acma_bitti(kapi: Node, basarili: bool)
