import 'package:flutter/material.dart';

import 'guide_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Guides content, Turkish (Phase 18). Formal Turkish (siz form) in
// short, simple sentences for low-literacy readers. Says exactly the
// same thing as the German reference (guides_de.dart): same facts,
// same figures (checked November 2026 against make-it-in-germany.com
// and anerkennung-in-deutschland.de). No em-dashes in any string.
// ─────────────────────────────────────────────────────────────────────────────

const List<GuideTrack> kGuidesTr = [
  GuideTrack(
    id: 'exam',
    icon: Icons.school_rounded,
    title: 'Almanca sınavı, adım adım',
    subtitle: 'Doğru sınavdan sertifikanıza kadar',
    steps: [
      GuideStep(
        id: 'which_exam',
        icon: Icons.help_outline_rounded,
        title: 'Hangi sınava ihtiyacım var?',
        paragraphs: [
          'Farklı Almanca sınavları vardır. Doğru sınav hedefinize bağlıdır.',
          'Almanya\'da yaşıyorsanız ve bir entegrasyon kursuna katılıyorsanız, final sınavınız DTZ (Deutsch-Test für Zuwanderer) sınavıdır. Bu sınav A2 ve B1 seviyelerini ölçer.',
          'Ausbildung için normalde B1 seviyesine ihtiyacınız vardır. Birçok iş ve bir B2 kursu için kurumlar ve şirketler B1 veya B2 seviyesinde telc, Goethe veya ÖSD sertifikası ister.',
          'Üniversite için yüksek bir seviyeye ihtiyacınız vardır: telc Deutsch C1 Hochschule, DSH sınavı veya dil sertifikası ile birlikte TestAS. Üniversitenize hangi sınavları kabul ettiğini sorunuz.',
          'Bir sınav için ödeme yapmadan önce, kuruma veya şirkete hangi sertifikayı istediğini sorunuz. Böylece doğru sınava bir kez girersiniz.',
        ],
      ),
      GuideStep(
        id: 'know_level',
        icon: Icons.speed_rounded,
        title: 'Seviyenizi öğrenin',
        paragraphs: [
          'Sınavdan önce seviyenizi öğreniniz: A1, A2, B1, B2 veya C1.',
          'Birçok dil okulu ücretsiz bir seviye tespit sınavı (Einstufungstest) sunar. Sınav kısadır. Biraz okur, yazar ve konuşursunuz. Seviyenizi hemen alırsınız.',
          'Önemli: Son sertifikanız yaklaşık 6 aydan daha eskiyse, birçok okul bir sonraki kurstan önce yeni bir seviye tespit sınavı ister.',
          'Kendinize karşı dürüst olunuz. Doğru seviyedeki bir sınavı geçmek daha kolaydır.',
        ],
        actions: [GuideAction.deutschCourses],
      ),
      GuideStep(
        id: 'register',
        icon: Icons.how_to_reg_rounded,
        title: 'Resmi yoldan kaydolun',
        paragraphs: [
          'Yalnızca telc, Goethe-Institut veya ÖSD kurumlarının resmi web sitelerinden ya da lisanslı bir sınav merkezinde kaydolunuz.',
          'Sınav yerleri sınırlıdır ve hızla dolar. Sınav tarihinizi öğrenir öğrenmez erken kaydolunuz.',
          'Yalnızca resmi sınav ücretini ödeyiniz. Makbuzu ve onayı saklayınız.',
        ],
        documents: [
          'Pasaportunuz veya kimlik kartınız',
          'Sınav ücreti, merkezin istediği şekilde ödenir (kart veya banka havalesi)',
        ],
        warning:
            'Size sınav yeri veya sertifika vaat eden bir aracıya veya acenteye asla para ödemeyiniz. Toplulukta bildirildiğine göre, Pakistan\'da aracılar bir Goethe B1 kaydı için yaklaşık \$300 alır. Bu yer güvenli değildir ve satın alınan bir sertifika değersizdir ve size büyük sorunlar getirebilir. Kayıt yalnızca resmi web sitelerinde güvenlidir.',
        links: [
          GuideLink(
            url: 'https://www.telc.net/en/',
            label: 'telc, resmi web sitesi',
          ),
          GuideLink(
            url: 'https://www.goethe.de/en',
            label: 'Goethe-Institut, resmi web sitesi',
          ),
        ],
      ),
      GuideStep(
        id: 'prepare',
        icon: Icons.menu_book_rounded,
        title: 'İyi hazırlanın',
        paragraphs: [
          'Her sınavın 4 bölümü vardır: Lesen (okuma), Hören (dinleme), Schreiben (yazma) ve Sprechen (konuşma).',
          'Deneme sınavları (Modelltests) ile pratik yapınız. Bunlar size gerçek görevleri ve süreyi gösterir. Bunları telc, Goethe ve ÖSD web sitelerinde ücretsiz bulabilirsiniz.',
          'Schreiben için sabit cümleler (Redemittel) öğreniniz. Açık bir yapı iyi puan getirir: bir selamlama, konunuz, bir gerekçe ve dostça bir kapanış.',
          'Birçok öğrencinin kullandığı kitaplar: dil bilgisi için Grammatik Aktiv, B1 ve B2 için ders kitabı olarak Aspekte ve dinleme ve konuşma pratiği için Hören und Sprechen.',
          'Her gün yüksek sesle konuşma pratiği yapınız, en iyisi bir partnerle veya bir kursta.',
        ],
      ),
      GuideStep(
        id: 'exam_day',
        icon: Icons.event_rounded,
        title: 'Sınav günü',
        paragraphs: [
          'Davetiyenizde yazdığı gibi erken geliniz. Geç kalırsanız içeri giremezsiniz.',
          'Pasaportunuz veya kimlik kartınız olmadan sınava giremezsiniz.',
          'Telefonlar kapalı olmalı ve kaldırılmalıdır. Çoğu sınavda sözlük kullanamazsınız.',
          'Sınav bölüm bölüm ilerler: Lesen, Hören, Schreiben, Sprechen. Konuşma bölümü genellikle çiftler halinde yapılır.',
          'Sakin kalınız. Bir görevi anlamazsanız, bölüm başlamadan önce sınav görevlilerine sorunuz.',
        ],
        documents: [
          'Pasaport veya kimlik kartı',
          'Davetiyeniz veya kayıt onayınız',
        ],
      ),
      GuideStep(
        id: 'results',
        icon: Icons.workspace_premium_rounded,
        title: 'Sonuçlar ve sertifikanız',
        paragraphs: [
          'Sonuçlar zaman alır, genellikle birkaç hafta sürer. Merkez, sonuçları nasıl alacağınızı size söyler, genellikle çevrimiçi veya posta ile.',
          'Sınavın her bölümünde yeterli puan aldığınızda geçersiniz. Çok zayıf bir bölüm, geçemediğiniz anlamına gelebilir.',
          'Geçtiğinizde, seviyenizin yazılı olduğu bir sertifika (Zertifikat) alırsınız. Aslını güvende tutunuz ve kopyalarını çıkarınız.',
          'Kurumlar ve şirketler genellikle aslını veya onaylı bir kopyayı görmek ister. Tek aslınızı asla vermeyiniz.',
        ],
      ),
      GuideStep(
        id: 'if_fail',
        icon: Icons.refresh_rounded,
        title: 'Geçemezseniz',
        paragraphs: [
          'Vazgeçmeyiniz. Birçok kişinin iki denemeye ihtiyacı olur.',
          'Sınava tekrar girebilirsiniz. telc ile, kaldığınız bölümü bir yıl içinde genellikle tek başına tekrarlayabilirsiniz. Sınavınız için neyin mümkün olduğunu sınav merkezinize sorunuz.',
          'Sonucun yanlış olduğunu düşünüyorsanız, enstitüden sonucunuzu tekrar kontrol etmesini isteyebilirsiniz. Bunun bir son tarihi ve bazen bir ücreti vardır. Hızlıca sorunuz.',
          'Puanlarınıza bakınız. Zayıf bölümün pratiğini yapınız, sonra tekrar kaydolunuz.',
        ],
      ),
    ],
  ),
  GuideTrack(
    id: 'ausbildung',
    icon: Icons.engineering_rounded,
    title: 'Yurt dışından Ausbildung, adım adım',
    subtitle: 'Ülkenizdeki planınızdan Almanya\'daki ilk gününüze kadar',
    steps: [
      GuideStep(
        id: 'check_yourself',
        icon: Icons.checklist_rounded,
        title: 'Önce kendinizi kontrol edin',
        paragraphs: [
          'Bir okul bitirme sertifikasına ihtiyacınız vardır. Birçok Ausbildung işi için, Alman Hauptschulabschluss veya Realschulabschluss gibi bir sertifika yeterlidir. Bu, şirkete bağlıdır.',
          'Ausbildung için sabit bir yaş sınırı yoktur. Yetişkinler de başlayabilir.',
          'Size uygun bir alan seçiniz. Bu alanlar birçok stajyer arar: Pflege (bakım), MFA (tıbbi asistan), Fachinformatiker (bilişim), Elektroniker (elektrikçi), Mechatroniker, Verkäufer (satış), Koch (aşçı) ve Lagerlogistik (depo lojistiği).',
          'Dürüstçe düşününüz: Almanca öğrenebilir miyim, Almanya\'da yaşayabilir miyim ve aynı anda bir şirkette çalışıp okula gidebilir miyim? Ausbildung tam olarak budur.',
        ],
      ),
      GuideStep(
        id: 'recognition',
        icon: Icons.verified_rounded,
        title: 'Sertifikalarınızı tanıttırın',
        paragraphs: [
          'Almanya, okul sertifikanızın neye karşılık geldiğini bilmelidir. Buna Anerkennung (tanıma) denir.',
          'Okul bitirme sertifikası için, eğitim almak istediğiniz Alman eyaletinin sertifika tanıma dairesi (Zeugnisanerkennungsstelle) sorumludur. Doğru daireyi anerkennung-in-deutschland.de adresindeki Recognition Finder ile bulabilirsiniz.',
          'Sertifikanız için genellikle ülkenizdeki bakanlıktan bir mühür ve yeminli bir tercümandan onaylı bir Almanca çeviri (beglaubigte Übersetzung) gerekir.',
          'Ödeme yapmadan önce sorunuz: Jobcenter veya Agentur für Arbeit, belgeler iş veya Ausbildung için gerekli olduğunda çeviri ücretini bazen öder.',
        ],
        documents: [
          'Okul bitirme sertifikanız (aslı)',
          'Ülkeniz veriyorsa, bakanlıktan bir mühür veya yasallaştırma',
          'Sertifikanızın onaylı Almanca çevirisi',
        ],
        links: [
          GuideLink(
            url: 'https://www.anerkennung-in-deutschland.de',
            label: 'Recognition Finder, resmi web sitesi',
          ),
        ],
      ),
      GuideStep(
        id: 'learn_german',
        icon: Icons.translate_rounded,
        title: 'Almanca öğrenin',
        paragraphs: [
          'Ausbildung vizesi için kural olarak sertifika ile birlikte Almanca B1 seviyesine ihtiyacınız vardır. Birçok şirket B2 seviyesinden memnun olur ve hemşirelik ve bakım için B2 genellikle gereklidir.',
          'Almanca öğrenmek zaman alır. B1 için birçok aylık bir öğrenme süresi planlayınız ve B2 için daha fazla zaman ayırınız. Şimdi, kendi ülkenizde başlayınız.',
          'Bir kursta öğreniniz ve sonunda bir sınava giriniz, böylece bir sertifikanız olur. Bu uygulamadaki sınav rehberi size yolu adım adım gösterir.',
        ],
        actions: [GuideAction.examGuide],
      ),
      GuideStep(
        id: 'find_place',
        icon: Icons.search_rounded,
        title: 'Yurt dışından bir Ausbildungsplatz bulun',
        paragraphs: [
          'Çoğu Ausbildung ağustos veya eylül ayında başlar. Şirketler stajyerleri erken arar: başlangıçtan 6 ila 12 ay önce başvurunuz.',
          'Bu uygulamada Ausbildung bölümünde ve IHK iş panosunda arama yapınız. İlanı dikkatlice okuyunuz: şirket ne istiyor?',
          'Başvurunuz, Almanca bir CV (Lebenslauf) ve bir ön yazıdır (Anschreiben). Bu uygulama ikisini de sizinle birlikte oluşturur.',
          'Birçok şirkete başvurunuz. Tek bir cevabı beklemeyiniz.',
        ],
        actions: [
          GuideAction.ausbildungSearch,
          GuideAction.cvBuilder,
          GuideAction.coverLetter,
        ],
      ),
      GuideStep(
        id: 'money',
        icon: Icons.euro_rounded,
        title: 'Sözleşmeyi imzalayın ve parayı kontrol edin',
        paragraphs: [
          'Bir şirket evet derse, bir eğitim sözleşmesi (Ausbildungsvertrag) imzalarsınız. Sözleşmeyi dikkatlice okuyunuz: maaş (Vergütung), çalışma saatleri, izin günleri ve başlangıç tarihi.',
          'Vize için paranızın yaşamaya yetmesi gerekir. 2026 kuralı: ayda en az €822 net veya €1,048 brüt eğitim maaşı ile geçim paranız güvende sayılır.',
          'Okul temelli bir Ausbildung genellikle maaş ödemez. O zaman, bloke bir hesaptan, bir burstan veya bir taahhüt beyanından (Verpflichtungserklärung) ayda en az €959 net göstermeniz gerekir.',
          'Eğitim maaşınız yukarıdaki tutardan düşükse, eksik kısmı başka bir şekilde göstermeniz gerekir, örneğin bloke bir hesaptaki (Sperrkonto) para ile veya bir taahhüt beyanı ile.',
          'Bu tutarlar değişir. Vize randevunuzdan önce, en güncel tutarları make-it-in-germany.com adresinde kontrol ediniz.',
        ],
        documents: [
          'Eğitim sözleşmeniz (Ausbildungsvertrag)',
          'Paranızın kanıtı: sözleşmedeki maaş, bloke hesap belgesi veya taahhüt beyanı',
        ],
        warning:
            'Size çok para karşılığında bir sözleşme veya vize vaat eden bir acenteye asla para ödemeyiniz. Gerçek bir şirket Ausbildungsplatz yerini asla satmaz ve ödeme yapmak vizeyi güvenli hale getirmez.',
      ),
      GuideStep(
        id: 'visa',
        icon: Icons.flight_takeoff_rounded,
        title: 'Vizeye başvurun',
        paragraphs: [
          'İmzalanmış sözleşme ile, ülkenizdeki Alman büyükelçiliğine veya konsolosluğuna mesleki eğitim vizesi (İkamet Yasası madde 16a) için başvurursunuz. Birçok ülkede başvuruyu çevrimiçi başlatırsınız, Dışişleri Bakanlığının Konsolosluk Hizmetleri Portalında.',
          'Randevunuzu erken alınız. Bekleme süreleri uzun olabilir.',
          'Randevuda, tüm belgeleri asılları ve kopyaları ile birlikte getiriniz. Vize ücreti €75 tutarındadır ve yerel para biriminizle ödenir.',
          'Seyahatiniz ve Almanya\'daki başlangıcınız için sağlık sigortasına da ihtiyacınız vardır. Büyükelçilik size neyi kabul ettiğini söyler.',
        ],
        documents: [
          'Pasaportunuz (geçerli)',
          'İmzalanmış eğitim sözleşmesi',
          'Tanıma ve onaylı çeviri ile birlikte okul sertifikanız',
          'Almanca dil sertifikanız (B1 veya daha yüksek)',
          'Paranızın kanıtı (önceki adıma bakınız)',
          'Sağlık sigortası kanıtı',
          'Vize başvuru formu ve pasaport fotoğrafları',
        ],
        warning:
            'Hiç kimse size vize vaat edemez. Yalnızca büyükelçilik karar verir. Garantili vize satan kişiler paranızı alır ve size hiçbir şey vermez. Toplulukta bildirildiğine göre, gruplarda aracılar insanlardan bir Ausbildung vizesi için €9,000 istedi. Bu para kaybolmuştur.',
        links: [
          GuideLink(
            url:
                'https://www.make-it-in-germany.com/en/visa-residence/types/training',
            label: 'Make it in Germany, eğitim vizesi',
          ),
        ],
      ),
      GuideStep(
        id: 'arrive',
        icon: Icons.home_rounded,
        title: 'Seyahat edin ve Almanya\'ya varın',
        paragraphs: [
          'Ausbildung başlamadan önce Almanya\'da olacak şekilde seyahat ediniz. Giriş vizeniz yalnızca kısa bir süre için geçerlidir.',
          'Taşındıktan sonraki ilk 14 gün içinde, adresinizi Bürgerbüro kurumuna kaydettiriniz. Buna Anmeldung denir. Bir belge (Meldebestätigung) alırsınız. Bu belgeye her şey için ihtiyacınız vardır.',
          'Sonra Ausländerbehörde kurumundan bir randevu alınız ve giriş vizeniz bitmeden önce Ausbildung için oturma iznine başvurunuz.',
          'Bir banka hesabı açınız, böylece maaşınız size ulaşabilir.',
          'Bu uygulama, randevularınız için mektupları yazabilir. Resmi mektupları kullanınız.',
        ],
        documents: [
          'Vizeniz ile birlikte pasaportunuz',
          'Eğitim sözleşmeniz',
          'Meldebestätigung belgeniz (bunu Anmeldung sırasında alırsınız)',
        ],
        actions: [GuideAction.officialLetters],
      ),
    ],
  ),
];
