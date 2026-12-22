# -*- coding: utf-8 -*-
"""Rebuild zChinese 2.0 dictionaries from a legacy dictionary folder and a frequency table."""

import argparse
import os, sys, json, hashlib, collections

ap = argparse.ArgumentParser(description=__doc__)
ap.add_argument('--legacy-dict', default='legacy_dict', help='legacy dictionary folder (BIG-KEY, BIG-TEXT)')
ap.add_argument('--freq', default='freq_all.txt', help='word frequency table: word<TAB>frequency')
ap.add_argument('--out', default='dict', help='output dictionary folder')
args = ap.parse_args()
SRC = args.legacy_dict
OUT = args.out
FREQ = args.freq
os.makedirs(OUT, exist_ok=True)
NL = '\r\n'

def write_lines(path, lines):
    with open(path, 'w', encoding='utf-8', newline='') as f:
        for x in lines:
            f.write(x + NL)

# 1) frequency map
freq = {}
with open(FREQ, encoding='utf-8', errors='ignore') as f:
    for line in f:
        p = line.rstrip('\r\n').split('\t')
        if len(p) >= 2 and p[0].strip():
            try: freq[p[0].strip()] = int(p[1])
            except ValueError: pass
print('freq_all', len(freq))

namecats = {'中文人名':'cn', '古代人名':'ancient', '日译人名':'ja', '英译人名':'en'}
general = {}
names = {k:set() for k in namecats.values()}
# Every single character that appears in the frequency table belongs to the
# general lexicon; this prevents common function characters (e.g. 和) from
# being scored as out-of-vocabulary.
for _w, _fq in freq.items():
    if len(_w) == 1 and _w not in general:
        general[_w] = _fq

kp = os.path.join(SRC, 'BIG-KEY', '小型键值词库650万.txt')
with open(kp, encoding='utf-8', errors='ignore') as f:
    for line in f:
        line = line.rstrip('\r\n')
        if '=' not in line: continue
        w, cs = line.split('=', 1)
        w = w.strip()
        if not w: continue
        cats = cs.split(',')
        nb = [namecats[c] for c in cats if c in namecats]
        gc = [c for c in cats if c not in namecats]
        if gc:
            fq = freq.get(w)
            if fq is not None:
                general[w] = fq
            elif len(w) == 1:
                general[w] = len(gc) * 100
            elif len(gc) >= 3:
                general[w] = len(gc) * 10
        for k in nb:
            names[k].add(w)
print('general from key', len(general), 'names', {k:len(v) for k,v in names.items()})

# 2) merge BIG-TEXT name files as well (union)
bt = os.path.join(SRC, 'BIG-TEXT')
for fn, k in [('中文人名.txt','cn'),('古代人名.txt','ancient'),('日译人名.txt','ja'),('英译人名.txt','en')]:
    with open(os.path.join(bt, fn), encoding='utf-8', errors='ignore') as f:
        for line in f:
            w = line.strip()
            if len(w) >= 2: names[k].add(w)

# Curated extras: well-known names that are missing from the old generated
# lists or were categorised only as ordinary words.  Kept small and neutral.
extra_names = {
  'cn': ['王小明','张伟','王芳','李娜','刘洋','陈静','杨帆','赵敏','李雷','韩梅梅',
         '周杰','林晓','黄磊','吴敏','徐静','孙浩','马超','朱婷','胡歌','郭靖','杨过','小龙女'],
  'ancient': ['李白','杜甫','白居易','苏轼','欧阳修','王安石','李清照','辛弃疾','陆游','王维',
              '孟浩然','韩愈','柳宗元','罗贯中','施耐庵','吴承恩','曹雪芹','蒲松龄','司马迁',
              '司马光','诸葛亮','曹操','刘备','孙权','关羽','张飞','赵云','周瑜','花木兰',
              '祖冲之','张衡','鲁迅','老舍','巴金','茅盾','冰心','钱钟书','郭沫若'],
  'ja': ['田中太郎','山田太郎','佐藤健','铃木一郎','高桥美咲','渡边翔太','伊藤结衣','中村拓海',
         '小林葵','加藤健太','吉田真由','山本大辅','松本润','井上阳菜','木村拓哉','村上春树',
         '宫崎骏','新海诚','东野圭吾','川端康成','夏目漱石','芥川龙之介','太宰治'],
  'en': ['约翰','玛丽','汤姆','杰克','露西','爱丽丝','大卫','迈克尔','詹姆斯','威廉','查理',
         '亨利','乔治','亚历山大','凯瑟琳','伊丽莎白','维多利亚','安娜','索菲亚','艾玛',
         '奥利弗','哈利','罗恩','赫敏','牛顿','达尔文','莎士比亚','贝多芬','莫扎特','梵高']
}
for _k, _arr in extra_names.items():
    for _w in _arr:
        if len(_w) >= 2:
            names[_k].add(_w)

# Keep the complete name dictionaries; a word present in both tables is
# labelled as a name by the segmenter while still using its general frequency.
for k in names:
    names[k] = {w for w in names[k] if len(w) >= 2}
print('names kept', {k:len(v) for k,v in names.items()})

# write general lexicon sorted by frequency desc then word
items = sorted(general.items(), key=lambda kv: (-kv[1], kv[0]))
lex_path = os.path.join(OUT, 'lexicon.tsv')
write_lines(lex_path, ['%s\t%d' % (w, fq) for w, fq in items])

for k, fn in [('cn','names_cn.txt'),('ancient','names_ancient.txt'),('ja','names_ja.txt'),('en','names_en.txt')]:
    arr = sorted(names[k])
    write_lines(os.path.join(OUT, fn), arr)

# 3) surname list (common single + compound) for heuristic out-of-dictionary recognition
single = '赵钱孙李周吴郑王冯陈褚卫蒋沈韩杨朱秦尤许何吕施张孔曹严华金魏陶姜戚谢邹喻柏水窦章云苏潘葛奚范彭郎鲁韦昌马苗凤花方俞任袁柳酆鲍史唐费廉岑薛雷贺倪汤滕殷罗毕郝邬安常乐于时傅皮卞齐康伍余元卜顾孟平黄和穆萧尹姚邵湛汪祁毛禹狄米贝明臧计伏成戴谈宋茅庞熊纪舒屈项祝董梁杜阮蓝闵席季麻强贾路娄危江童颜郭梅盛林刁钟徐邱骆高夏蔡田樊胡凌霍虞万支柯昝管卢莫经房裘缪干解应宗丁宣贲邓郁单杭洪包诸左石崔吉钮龚程嵇邢滑裴陆荣翁荀羊於惠甄曲家封芮羿储靳汲邴糜松井段富巫乌焦巴弓牧隗山谷车侯宓蓬全郗班仰秋仲伊宫宁仇栾暴甘钭厉戎祖武符刘景詹束龙叶幸司韶郜黎蓟薄印宿白怀蒲邰从鄂索咸籍赖卓蔺屠蒙池乔阴郁胥能苍双闻莘党翟谭贡劳逄姬申扶堵冉宰郦雍却璩桑桂濮牛寿通边扈燕冀郏浦尚农温别庄晏柴瞿阎充慕连茹习宦艾鱼容向古易慎戈廖庾终暨居衡步都耿满弘匡国文寇广禄阙东欧殳沃利蔚越夔隆师巩厍聂晁勾敖融冷訾辛阚那简饶空曾毋沙乜养鞠须丰巢关蒯相查后荆红游竺权逯盖益桓公'
compound = ['欧阳','太史','端木','上官','司马','东方','独孤','南宫','万俟','闻人','夏侯','诸葛','尉迟','公羊','赫连','澹台','皇甫','宗政','濮阳','公冶','太叔','申屠','公孙','慕容','仲孙','钟离','长孙','宇文','司徒','鲜于','司空','闾丘','子车','亓官','司寇','巫马','公西','颛孙','壤驷','公良','漆雕','乐正','宰父','谷梁','拓跋','夹谷','轩辕','令狐','段干','百里','呼延','东郭','南门','羊舌','微生','公户','公玉','公仪','梁丘','公仲','公上','公门','公山','公坚','左丘','公伯','西门','公祖','第五','公乘','贯丘','公皙','南荣','东里','东宫','仲长','子书','子桑','即墨','达奚','褚师']
sur = []
seen=set()
for c in single:
    if c not in seen: seen.add(c); sur.append(c)
for c in compound:
    if c not in seen: seen.add(c); sur.append(c)
write_lines(os.path.join(OUT, 'surnames_cn.txt'), sur)

# manifest
manifest = {'files': {}}
for fn in ['lexicon.tsv','names_cn.txt','names_ancient.txt','names_ja.txt','names_en.txt','surnames_cn.txt']:
    p=os.path.join(OUT,fn)
    data=open(p,'rb').read()
    manifest['files'][fn]={'bytes':len(data),'lines':data.count(b'\n'),'sha256':hashlib.sha256(data).hexdigest()}
manifest['general_words']=len(items)
manifest['names']={k:len(v) for k,v in names.items()}
manifest['surnames']=len(sur)
print(json.dumps(manifest, ensure_ascii=False, indent=2))
open(os.path.join(OUT,'manifest.json'),'w',encoding='utf-8').write(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
