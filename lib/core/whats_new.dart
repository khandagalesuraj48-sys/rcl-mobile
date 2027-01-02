/* WHAT IS NEW – told to the user when an update has come, and kept as a list in the app (3.185.0, asked 03-12-2026: "patch madhun jri
 * update ale tri user la ek pop up yeude ki ha ha update ala aahe, user ok bolel te close hoil – fkt information sathi … patch tyach kam
 * auto krt rahil … app madhech 'last update' as ek section – update madhe kay kay aahe – ani tyach khali sagli list").
 *   – The list is CODE (kNews, the newest first), not a file of the app: so a patch – which changes only the code – brings its own
 *     lines with it, and the phone needs to ask nobody what came.
 *   – At an opening: the newest entry this phone has not shown yet comes ONCE as a pop-up – OK closes it. Information only: nothing
 *     is downloaded, asked or stopped by it; the update itself has already happened by itself.
 *   – "Last update" (My profile, in the ERP and in HR): the newest entry on top, every earlier one below it.
 * A NEW ENTRY for every release / patch that changes what a person sees: a new id (one more than the newest), the day, short lines in
 * English and Marathi. */
import 'package:flutter/material.dart';

import 'api.dart' show Keep, apiAppTag;
import 'iphone.dart';
import 'lang.dart';
import '../ui/tokens.dart';
import '../ui/royal.dart';

class News {
  const News(this.id, this.day, this.en, this.mr);
  final int id;
  final String day;
  final List<String> en, mr;
}

/// The newest first.
const kNews = <News>[
  News(98, '02-01-2027', [
    'Emergency leave: “Edit” is beside Delete while it waits – the dates, full or half day, the cause and the reason. The approval starts again with the new details.',
    'The question of the person who approves, and your reply, stand on the emergency leave too.',
    'A leave can be asked on a weekly off or a holiday – nothing is taken from your balance for it.',
  ], [
    'तातडीची रजा: मंजुरी बाकी असेपर्यंत Delete सोबत “Edit” पण आहे – तारखा, पूर्ण किंवा अर्धा दिवस, कारणाचा प्रकार आणि कारण. नव्या माहितीसह मंजुरी पुन्हा सुरू होते.',
    'मंजूर करणाऱ्याचा प्रश्न आणि तुमचे उत्तर आता तातडीच्या रजेवरही दिसते.',
    'Weekly off किंवा holiday च्या दिवशीही रजेचा अर्ज करता येतो – त्यासाठी balance मधून काहीही कमी होत नाही.',
  ]),
  News(97, '02-01-2027', [
    'Each module shows only its own notifications: in HR only HR\'s, in Vehicle only Vehicle\'s – the cards that open by themselves, the list, the count on the bell, “Waiting for you” and Clear all.',
    'Another module\'s notification still comes in your phone\'s notification bar; press it and its own page opens.',
    'Overtime for every machinery: where “Overtime” is on in Asset Master, “+ Overtime” is there on an entry by hours, time, trips or day too – not only by KM. Its own hours and diesel stay as they are.',
  ], [
    'प्रत्येक module मध्ये फक्त त्याच्याच सूचना: HR मध्ये फक्त HR च्या, Vehicle मध्ये फक्त Vehicle च्या – आपोआप उघडणारी cards, यादी, bell वरचा आकडा, “Waiting for you” आणि Clear all.',
    'दुसऱ्या module ची सूचना phone च्या notification bar मध्ये आधीसारखीच येते; ती दाबली की तिचे page उघडते.',
    'प्रत्येक machinery साठी Overtime: Asset Master मध्ये “Overtime” सुरू असेल तर तास, वेळ, trip किंवा day वरच्या entry लाही “+ Overtime” दिसेल – फक्त KM ला नाही. तिचे स्वतःचे तास आणि diesel तसेच राहतात.',
  ]),
  News(96, '01-01-2027', [
    'Diesel average is now on the diesel used: opening + issued − what was found in the tank at the end.',
    'The working is written under the average in the Log Book print and in the reports.',
    'No tank check: the average is “Estimated – Unverified” – never shown as Good.',
    'Bills already submitted open and print exactly as they were.',
    'My Attendance → Salary: last month\'s salary beside this month\'s.',
  ], [
    'Diesel average आता वापरलेल्या diesel वर येतो: opening + दिलेले − शेवटी tank मध्ये मोजलेले.',
    'Log Book print आणि reports मध्ये average खाली त्याचा हिशोब दिसतो.',
    'Tank check नसेल तर average “Estimated – Unverified” – तो Good म्हणून कधीच दिसत नाही.',
    'आधी submit झालेली bills जशी होती तशीच उघडतात आणि print होतात.',
    'My Attendance → Salary: या महिन्याबरोबर मागच्या महिन्याचा पगारही दिसतो.',
  ]),
  News(95, '01-01-2027', [
    'What HR enters for your salary is in Salary › Salary changes: days or an amount deducted, arrears, and why.',
    '“This is not right”: write to HR there. The answer comes in the same place.',
    'A loan or advance entered by HR starts only after you agree with an OTP.',
    'Approvals: see the salary before and after, and the documents.',
  ], [
    'HR ने पगारात केलेला बदल Salary › पगारातले बदल इथे दिसतो: कापलेले दिवस किंवा रक्कम, थकीत पगार आणि कारण.',
    '“हे बरोबर नाही”: तिथूनच HR ला लिहा. उत्तर त्याच ठिकाणी येते.',
    'HR ने टाकलेले loan किंवा advance तुम्ही OTP ने मान्य केल्यावरच सुरू होते.',
    'Approvals: पगार आधी आणि नंतर किती, आणि कागद पाहता येतात.',
  ]),
  News(94, '01-01-2027', [
    'Ask a question on every request in Approvals: emergency leave, bank change, new employee. The answer comes on the same card.',
    'A bank change shows in red when the IFSC belongs to another bank.',
    'Fuel Transfer: add photos, as in Issue and Inward.',
    'Edit Log Book: “Meter changed” for a new meter.',
  ], [
    'Approvals मधील प्रत्येक विनंतीवर प्रश्न विचारा: emergency leave, bank change, नवीन employee. उत्तर त्याच card वर येते.',
    'IFSC दुसऱ्या bank चा असेल तर bank change लाल रंगात दिसतो.',
    'Fuel Transfer: Issue आणि Inward सारखे photos जोडा.',
    'Edit Log Book: नवीन meter साठी “Meter changed”.',
  ]),
  News(93, '01-01-2027', [
    'A new look for the whole app: one clear lettering, one blue, calmer cards.',
    'Dark mode on every page, as your phone is set.',
    'The bar at the bottom floats and is the same in every module.',
    'Everything works as before. Only the look has changed.',
  ], [
    'संपूर्ण app ला नवीन रूप: एकच स्पष्ट अक्षर, एकच निळा रंग, साधी cards.',
    'प्रत्येक page वर dark mode, तुमच्या phone च्या setting प्रमाणे.',
    'खालचा bar सर्व modules मध्ये एकसारखा.',
    'सगळं काम पूर्वीसारखंच. फक्त रूप बदललं आहे.',
  ]),
  News(92, '31-12-2026', [
    'Press the Lion: posts open one after another by themselves, or slide them with a finger.',
    'Today\'s birthdays on cards with balloons and crackers. Slide, see who, send a wish.',
    'Your own birthday: a big wish as soon as the app opens.',
    'A wish from the Managing Director or a director opens in its own gold card.',
  ], [
    'Lion दाबा: posts एकामागून एक आपोआप येतात, किंवा बोटाने सरकवा.',
    'आजचे वाढदिवस cards वर, फुगे आणि फटाक्यांसह. सरकवा, कोणाचे ते पाहा, शुभेच्छा द्या.',
    'तुमचा वाढदिवस: app उघडताच मोठी शुभेच्छा.',
    'Managing Director किंवा Director यांची शुभेच्छा वेगळ्या सोनेरी card मध्ये.',
  ]),
  News(91, '31-12-2026', [
    'Attendance location runs from IN to OUT, also when the app is closed or the phone is locked. A notice stays on until OUT.',
    'If the phone stops it, tap the notice once.',
    'New: Fuel Debit Check. Fuel given but not yet debited, party by party.',
    'Bill: earlier fuel, the contractor\'s invoice and the First Hour as on the web.',
    'Bill Summary: net payable of each machinery.',
  ], [
    'हजेरीचे location IN ते OUT सुरू राहते, app बंद किंवा phone lock असला तरी. OUT पर्यंत सूचना दिसते.',
    'Phone ने ते थांबवले तर सूचनेवर एकदा दाबा.',
    'नवीन: Fuel Debit Check. दिलेले पण debit न झालेले fuel, party नुसार.',
    'Bill: आधीचे fuel, contractor चे invoice आणि First Hour, web प्रमाणेच.',
    'Bill Summary: प्रत्येक machinery चे net payable.',
  ]),
  News(90, '30-12-2026', [
    'My Tasks: For Me, By Me and All Sites. Press a person to see the tasks, press a task to open its chat.',
    'One task for many people. Edit it, hand it over or delete it.',
    'The Lion opens the new Advertise Corner: photos and videos on one wall.',
    'Today\'s birthdays open by themselves. Send a wish.',
    'Emergency leave: the approver can change the days.',
    'My Team: a manager\'s own details come first.',
  ], [
    'माझी कामे: माझ्यासाठी, मी दिलेली, सगळ्या Sites. व्यक्ती दाबा: कामे. काम दाबा: त्याचा chat.',
    'एकच काम अनेकांना द्या. बदला, दुसऱ्याला द्या किंवा काढा.',
    'Lion दाबा: नवीन Advertise Corner, photos आणि videos एकाच ठिकाणी.',
    'आजचे वाढदिवस आपोआप दिसतात. शुभेच्छा द्या.',
    'तातडीची रजा: मंजूर करणारे दिवस बदलू शकतात.',
    'माझी टीम: manager ची माहिती आधी दिसते.',
  ]),
  News(89, '29-12-2026', [
    'Home: four cards – My team, My tasks, My approvals, My attendance. Lion, Home and Menu below.',
    'My attendance: Calendar, Leave, Regularize and Salary in one place.',
    'Press the Lion: a fan of pictures opens. Turn it, press one and see what is new.',
    'Notifications: what needs you is on top, then the new ones, then what you have read.',
    'My team: Birthdays of every site; a person\'s details come first.',
  ], [
    'Home वर चार cards: माझी टीम, माझी कामे, माझ्या मंजुऱ्या, माझी हजेरी. खाली Lion, Home आणि Menu.',
    'माझी हजेरी: Calendar, रजा, Regularize आणि पगार एकाच ठिकाणी.',
    'Lion दाबा: चित्रांचा पंखा उघडतो. फिरवा, दाबा आणि नवीन काय ते पहा.',
    'सूचना: तुमची कृती हवी ते सगळ्यात वर, मग नवीन, मग वाचलेले.',
    'माझी टीम: सगळ्या sites चे वाढदिवस; माणसाची माहिती आधी दिसते.',
  ]),
  News(88, '29-12-2026', [
    'My tasks: tasks and chat in one place. Press a name to see that person\'s work, then the task to chat. Search finds everything.',
    'Give a task to anybody. New, opened and completed are easy to see. Quick chat disappears by itself.',
    'Chat shows sent, delivered and read with the time.',
    'Regularization: Personal or Official. Office work is not counted in your monthly limit.',
    'New notifications open as a big card on any page. The font of before is back.',
  ], [
    'My tasks: काम आणि chat एकाच ठिकाणी. नावावर दाबा, त्याची कामं दिसतात; कामावर दाबा, chat उघडते. Search मध्ये सगळे सापडते.',
    'कोणालाही काम द्या. नवीन, उघडलेले, पूर्ण लगेच दिसते. Quick chat आपोआप जाते.',
    'Chat मध्ये पोहोचले आणि वाचले, वेळेसह.',
    'Regularization: Personal किंवा Official. ऑफिसचे काम महिन्याच्या मर्यादेत धरत नाही.',
    'नवीन notification कोणत्याही page वर मोठ्या card मध्ये. आधीचा font परत.',
  ]),
  News(87, '29-12-2026', [
    'Home: Chat in the bottom bar, My tasks, a steady map, and new messages and approvals as pop-up cards.',
    'Attendance and leave together: Calendar and Apply leave on one page. All approvals are only in Approvals.',
    'My tasks: tasks given to me and by me, with search and reminder. Photo or PDF is optional.',
    'Chat for work: every chat has a subject and closes when the work is completed.',
    'Add a photo or PDF from Camera, Gallery or Files in every form. New look, new fonts and simple English.',
  ], [
    'Home: खाली Chat, My tasks, स्थिर map, आणि नवीन messages व approvals मोठ्या pop-up card मध्ये.',
    'Attendance आणि Leave एकत्र: Calendar आणि Apply leave एकाच page वर. सगळे approvals फक्त Approvals मध्ये.',
    'My tasks: मला दिलेली आणि मी दिलेली कामं, search आणि reminder सह. Photo किंवा PDF सक्तीचा नाही.',
    'कामासाठी Chat: प्रत्येक chat ला विषय, काम पूर्ण झाले की chat बंद.',
    'प्रत्येक form मध्ये Camera, Gallery किंवा Files मधून photo / PDF जोडा. नवीन रूप, नवीन fonts, सोपे English.',
  ]),
  News(86, '29-12-2026', [
    'HR has a new royal look in dark blue and gold – Home, Attendance, Leave, My team, documents and notifications.',
    'Home: the greeting and the bell stand on your blue card; your work locations on a map at the end.',
    'Attendance: PUNCH IN is green, PUNCH OUT is red, a present day is green again.',
    'After IN and OUT: new words of motivation, team work and good habits.',
    'My team: change the reporting manager of anybody under you – also to yourself.',
  ], [
    'HR ला नवीन royal रूप – गडद निळा आणि gold: Home, Attendance, Leave, My team, documents, notifications.',
    'Home: greeting आणि bell तुमच्या निळ्या card वर; कामाची ठिकाणं शेवटी map वर.',
    'Attendance: PUNCH IN हिरवा, PUNCH OUT लाल, हजर दिवस पुन्हा हिरवा.',
    'IN आणि OUT नंतर: प्रेरणा, टीमवर्क आणि चांगल्या सवयींचे नवीन संदेश.',
    'My team: तुमच्या खालच्या कोणाचाही reporting manager बदला – स्वतःकडेही.',
  ]),
  News(85, '28-12-2026', [
    'Home fits on one screen on every phone. The ☰ menu is back; change module from every module.',
    'After IN and OUT: a new greeting every day, with the santoor sound, in the app’s language.',
    'Birthdays: fireworks, wishes with a card, GIF or photo, and thanks to each one.',
    'Messages: one place for chat, with photos, PDF and voice. Only the two of you can read them.',
    'My team: Lion’s look – who is on time, often late or often away.',
  ], [
    'Home प्रत्येक फोनवर एका screen मध्ये. ☰ menu आधीसारखा; प्रत्येक module मधून module बदला.',
    'IN आणि OUT नंतर रोज नवीन greeting, संतूरच्या आवाजासह, app च्या भाषेत.',
    'वाढदिवस: फटाके, card, GIF किंवा photo सह शुभेच्छा, आणि प्रत्येकाला धन्यवाद.',
    'Messages: chat एका ठिकाणी – photo, PDF, आवाज. फक्त तुम्ही दोघेच वाचू शकता.',
    'My team: Lion चा आढावा – कोण वेळेवर, कोण वारंवार उशिरा.',
  ]),
  News(84, '28-12-2026', [
    'My team for the HR office: Head Office HR sees all sites, a site\'s HR sees its own site – today live, the managers and their teams.',
    'A reporting manager\'s own team stays as it was.',
  ], [
    'My team – HR office साठी: Head Office HR ला सगळ्या साइट, साइटच्या HR ला त्यांची साइट – आजचे live, मॅनेजर आणि त्यांच्या टीम.',
    'Reporting manager ची स्वतःची टीम आहे तशीच.',
  ]),
  News(83, '28-12-2026', [
    'OUT: where your company allows OUT only some hours after IN, the Attendance page says from what time – before a selfie is taken.',
    'Emergency leave and late correction: your request shows whom it waits for, by name.',
    'Approvals: an emergency leave that waits for you stands there with its papers.',
  ], [
    'OUT: तुमच्या कंपनीत IN नंतर ठराविक तासांनीच OUT मारता येत असेल तर Attendance page वर किती वाजल्यापासून ते दिसते – selfie काढण्याआधीच.',
    'तातडीची रजा आणि उशिरा दुरुस्ती: तुमची विनंती कोणाकडे प्रलंबित आहे ते नावासह दिसते.',
    'Approvals: तुमच्याकडे आलेली तातडीची रजा कागदपत्रांसह तिथेच दिसते.',
  ]),
  News(82, '28-12-2026', [
    'IN / OUT: a punch that HR has not confirmed yet is never removed from the phone – however often the server, the internet or the photo\'s upload fails, and also when the app is closed. It goes by itself, once, with the time you pressed.',
    'If HR does not take a punch that waited, the reason stays on the Attendance page for two days.',
    'Camera switched off for you by HR: a punch cut on its way is kept and sent too.',
  ], [
    'IN / OUT: HR कडून खात्री न आलेली हजेरी phone मधून कधीच काढली जात नाही – server, internet किंवा photo चा upload कितीही वेळा अडला तरी, आणि app बंद केला तरी. ती आपोआप एकदाच जाते, तुम्ही press केलेल्या वेळेसह.',
    'थांबलेली हजेरी HR ने घेतली नाही तर कारण दोन दिवस Attendance page वर दिसते.',
    'HR ने तुमचा camera बंद ठेवला असेल: वाटेत अडकलेली हजेरी आता ठेवली जाते आणि पाठवली जाते.',
  ]),
  News(81, '28-12-2026', [
    'Approving a leave: "Change days & approve" – press the first and the last day you give on the calendar; the days given, not given, the balance and the day back at work are shown before you approve. Write why – he reads it.',
    'Your leave approved with fewer days: My requests shows what you asked, what is given, what is not, and the day you are back at work.',
    'Salary: direct + indirect – accommodation, car, driver and other things the company gives, and the assets with you and their value. Your own on the Salary page; a manager who may see salaries sees it in My team.',
    'My Work: the fixed work of your designation, every day from your IN. Send it in one minute – Done or Not done, a photo, and say it in your language. After your OUT the app shows what is left; your OUT never waits for it.',
    'My Work, for who has a team: who has not sent, one press to remind; give a task with a date and a photo – it closes only when you accept it.',
  ], [
    'रजा मंजूर करताना: "दिवस बदलून मंजूर करा" – calendar वर तुम्ही देता तो पहिला आणि शेवटचा दिवस दाबा; दिलेले दिवस, न दिलेले दिवस, balance आणि कामावर परत येण्याचा दिवस मंजूर करण्याआधीच दिसतो. कारण लिहा – तो वाचतो.',
    'तुमची रजा कमी दिवसांसाठी मंजूर झाली तर: माझ्या विनंत्या मध्ये मागितलेले, दिलेले, न दिलेले दिवस आणि कामावर परत येण्याचा दिवस दिसतो.',
    'पगार: direct + indirect – कंपनी देते ते घर, गाडी, driver आणि इतर; आणि तुमच्याकडचे assets व त्यांची किंमत. तुमचा स्वतःचा पगार पानावर; पगार पाहण्याची परवानगी असलेल्या manager ला माझी टीम मध्ये.',
    'My Work: तुमच्या पदाचे रोजचे ठरलेले काम, IN नंतर दिसते. एका मिनिटात पाठवा – झाले / झाले नाही, photo आणि मराठीत बोला. OUT नंतर काय राहिले ते app दाखवते; OUT त्यासाठी कधीही थांबत नाही.',
    'My Work, टीम असलेल्यांसाठी: कोणाचे राहिले ते दिसते, एका press ने आठवण; तारीख आणि photo सह काम द्या – तुम्ही accept केले तरच बंद होते.',
  ]),
  News(80, '27-12-2026', [
    'The menu is lighter: white cards, as the settings of a phone. Each thing is in one place only.',
    'Your site and your modules are on Home now, under your name – touch to change.',
    'My team is one row on Home. Inside it: My team and Our team.',
    'Language, password, privacy, app update and sign out are together under Settings. The leave & attendance rules are in Company policies.',
  ], [
    'Menu हलका केला: पांढरी cards, phone च्या Settings सारखी. प्रत्येक गोष्ट एकाच ठिकाणी.',
    'तुमची साइट आणि modules आता Home वर, नावाखाली – बदलायला दाबा.',
    'माझी टीम – Home वर एकच ओळ. आत: माझी टीम आणि आपली टीम.',
    'भाषा, password, privacy, app update आणि sign out एकत्र – Settings मध्ये. रजा व हजेरीचे नियम Company policies मध्ये.',
  ]),
  News(79, '27-12-2026', [
    'My team: everybody under you, down the whole reporting chain – IN, OUT, absent, not marked, leave, weekly off; each number opens its own list with photos.',
    'Press a person: today with the place on the map, the month as a calendar, leave history. Choose any day; find by name; filter by site, department or manager.',
    'This month beside the last one, departments, sites, the team calendar and the reporting chain as a map.',
  ], [
    'माझी टीम: तुमच्या खालचे सर्व जण, पूर्ण reporting साखळीप्रमाणे – IN, OUT, गैरहजर, नोंद नाही, रजा, साप्ताहिक सुट्टी; प्रत्येक आकडा दाबला की त्याचीच यादी, photo सह.',
    'नाव दाबा: आजची IN / OUT नकाशासह, महिना calendar मध्ये, रजेचा इतिहास. कोणताही दिवस निवडा; नावाने शोधा; साइट, विभाग किंवा manager प्रमाणे filter करा.',
    'हा महिना आणि मागचा महिना शेजारी, विभाग, साइट, टीम calendar आणि reporting साखळी नकाशासारखी.',
  ]),
  News(78, '27-12-2026', [
    'Photos are now taken inside the app itself – the number plate, the vehicle, the register, a bill, a paper. The app no longer closes and starts again while you take a photo, and what you typed stays.',
    'After a photo is taken it is shown: "Use photo" or "Take again". Two fingers zoom, a touch focuses, and there is a light for the night.',
  ], [
    'आता photo app च्या आतच काढला जातो – number plate, गाडी, register, bill, कागद. Photo काढताना app बंद होऊन पुन्हा सुरू होत नाही, आणि तुम्ही भरलेले तसेच राहते.',
    'Photo काढल्यावर तो दिसतो: "हा फोटो वापरा" किंवा "पुन्हा घ्या". दोन बोटांनी zoom, स्पर्श केला की focus, आणि रात्रीसाठी light आहे.',
  ]),
  News(77, '26-12-2026', [
    'Home: "My team" for reporting persons – how many are IN, not yet, off. My team shows the photo of each one\'s IN and OUT, today and on earlier days.',
    'Salary › Advance & loan: ask for a loan or a salary advance, see whose desk it is on, and month by month what is cut from your salary and what is left.',
    'My assets (menu): the laptop, mobile, SIM, bike … the company has given you. Say "received" for a new one; tell HR at once if one is lost or damaged.',
    'Small mobile (menu, for reporting persons and HR): mark the day of the people who have no app.',
    'Leave: how many days before a leave must be asked for is said as soon as the page opens.',
  ], [
    'Home वर "माझी टीम" (reporting person साठी): किती जण IN, किती बाकी, किती सुट्टीवर. माझी टीम मध्ये प्रत्येकाच्या IN आणि OUT चा photo – आजचा आणि मागच्या दिवसांचाही.',
    'पगार › Advance आणि loan: loan किंवा पगार advance मागा, request कोणाकडे आहे ते पाहा, आणि दर महिन्याला पगारातून किती कापले व किती बाकी ते पाहा.',
    'माझ्या वस्तू (menu): कंपनीने तुम्हाला दिलेला laptop, mobile, SIM, bike … नवीन वस्तू "मिळाली" असे सांगा; हरवली किंवा खराब झाली तर HR ला लगेच कळवा.',
    'Small mobile (menu, reporting person आणि HR साठी): ज्यांच्याकडे app नाही त्यांचा दिवस भरा.',
    'रजा: रजा किती दिवस आधी मागायची ते page उघडताच सांगितले जाते.',
  ]),
  News(76, '26-12-2026', [
    'Attendance reminder: what your phone still blocks is asked as soon as the app opens, one step after another. Until it is allowed, only a notification comes – not the popup.',
    '"Mark Attendance" on the reminder now opens Home, where you mark IN / OUT.',
  ], [
    'हजेरीची आठवण: phone मध्ये ज्या परवानग्या बंद आहेत त्या app उघडताच एकामागे एक मागितल्या जातात. त्या दिल्या नाहीत तर popup येत नाही, फक्त notification येते.',
    'आठवणीवरचे "हजेरी लावा" दाबले की आता Home उघडते – तिथेच IN / OUT लावा.',
  ]),
  News(75, '26-12-2026', [
    'Attendance reminder: where HR has switched it on, the phone reminds you with a screen, sound and vibration – from 30 minutes before your shift, every 10 minutes, until IN is marked; before the day closes, for OUT.',
    '"Mark Attendance" opens IN / OUT at once. "Ignore" closes that one; the next still comes. After IN / OUT is marked no more reminders come.',
    'Menu › Attendance alerts: what the reminder needs on this phone, "Fix now" and "Send a test alert" (only where HR has switched it on).',
    'HR opens faster: Home reads again only when something may have changed; "Try again" stands under an error that passes.',
  ], [
    'हजेरीची आठवण: HR ने चालू केली असेल तिथे phone screen, आवाज आणि vibration ने आठवण देतो – shift च्या 30 मिनिटे आधीपासून दर 10 मिनिटांनी, IN लावेपर्यंत; आणि दिवस बंद होण्याआधी OUT साठी.',
    '"हजेरी लावा" दाबले की IN / OUT लगेच उघडते. "आत्ता नको" ने फक्त ती आठवण बंद होते; पुढची येते. IN / OUT लागल्यावर आठवण येत नाही.',
    'Menu › हजेरीची आठवण: या phone वर आठवणीसाठी काय चालू हवे, "ठीक करा" आणि "Test करून बघा" (HR ने चालू केले असेल तिथेच).',
    'HR लवकर उघडते: काही बदलले असेल तेव्हाच Home पुन्हा वाचले जाते; तात्पुरत्या error खाली "Try again" आहे.',
  ]),
  News(74, '26-12-2026', [
    'IN / OUT: the internet gone or HR busy while it is being marked – your punch stays safe on the phone and is sent by itself, once. "Marked" is shown only when HR has it.',
    'Until then Home and the attendance page say "not marked yet" – no need to press again.',
    'Opens and marks faster; a slow internet or a late location is said on the screen.',
  ], [
    'IN / OUT: लावताना internet गेले किंवा HR व्यस्त असेल तर तुमची हजेरी phone मध्ये सुरक्षित राहते आणि आपोआप, एकदाच पाठवली जाते. "लागले" हे HR कडे पोहोचल्यावरच दिसते.',
    'तोपर्यंत Home आणि attendance page वर "अजून लागलेले नाही" दिसते – पुन्हा press करायची गरज नाही.',
    'लवकर उघडते आणि लवकर लागते; internet slow असेल किंवा location ला वेळ लागत असेल तर screen वर तसे लिहिलेले दिसते.',
  ]),
  News(73, '26-12-2026', [
    'IN / OUT: when the phone does not give its location, the app now asks it in two more ways by itself – the location comes sooner on such phones.',
    'If it still does not come, the message says step by step what to do on the phone.',
  ], [
    'IN / OUT: phone ने location दिले नाही तर app आता आपोआप आणखी दोन मार्गांनी location मागते – अशा phone वर location लवकर येईल.',
    'तरीही आले नाही तर phone वर काय करायचे ते message मध्ये step by step लिहिले आहे.',
  ]),
  News(72, '26-12-2026', [
    'Papers: if you do not have a paper, press "Not available" in the "Upload your papers" window itself – with a short reason. (Not for Aadhaar, the bank paper and the licence of a driver / an operator.)',
    'PAN card "Not available": give the PAN card within 1 month – the last day is shown. After that "Not available" is not offered again and IN / OUT stops until it is uploaded.',
    'The driving licence is asked of drivers and operators only.',
  ], [
    'कागदपत्रे: एखादा कागद नसेल तर "Upload your papers" च्या window मध्येच "उपलब्ध नाही" दाबा – थोडक्यात कारण लिहा. (Aadhaar, bank चा कागद आणि driver / operator चे licence यांसाठी नाही.)',
    'PAN कार्ड "उपलब्ध नाही" केले तर 1 महिन्यात PAN द्या – शेवटची तारीख दिसेल. त्यानंतर "उपलब्ध नाही" चा पर्याय परत मिळणार नाही आणि upload करेपर्यंत IN / OUT बंद राहील.',
    'Driving licence आता फक्त drivers आणि operators कडेच मागितले जाते.',
  ]),
  News(71, '26-12-2026', [
    'Company policies: when your company gives a policy, its pages open first. Read, press "Accept – get OTP" – when the OTP is filled the policy is accepted and the app opens.',
    'The OTP comes to your own mobile number and is read by itself; if the SMS does not come, get it by e-mail.',
    'Menu › Company policies: every policy, when you accepted it, all versions and your accepted PDF.',
  ], [
    'Company policies: कंपनीने policy दिली की तिची पाने आधी उघडतात. वाचा, "Accept करा – OTP मिळवा" दाबा – OTP भरला की policy accept होते आणि app उघडते.',
    'OTP तुमच्याच mobile number वर येतो आणि आपोआप भरतो; SMS आला नाही तर e-mail वर मिळवा.',
    'Menu › Company policies: सगळ्या policies, कधी accept केल्या, सगळे versions आणि accept केलेली PDF.',
  ]),
  News(70, '26-12-2026', [
    'Leave: a calendar shows the days you can apply for. Today and the next 5 days are grey – apply at least 5 days in advance. Until the final approval a leave is "Pending – not approved".',
    'Medical or unavoidable emergency: a separate request to HR – also for today or a day gone.',
    'Attendance: each day shows till when it can be regularized (24 hours after the shift ends). After that only HR can allow it, with proof.',
    'A day absent without an approval is shown as "Unauthorised Absence – Actual 1, Recorded 2".',
    'Menu → Leave & attendance policy: the rules in Marathi and English. Check your attendance every day.',
  ], [
    'रजा: कोणत्या दिवसांसाठी अर्ज करता येतो ते calendar मध्ये दिसते. आज आणि पुढील 5 दिवस राखाडी दिसतात – किमान 5 दिवस अगोदर अर्ज करा. अंतिम मंजुरीपर्यंत रजा "प्रलंबित – मंजूर नाही" असते.',
    'वैद्यकीय किंवा अपरिहार्य कारण: HR कडे वेगळी विनंती – आज किंवा गेलेल्या दिवसासाठीही.',
    'हजेरी: प्रत्येक दिवस कधीपर्यंत Regularize करता येतो ते दिसते (shift संपल्यापासून 24 तास). त्यानंतर फक्त पुराव्यासह HR परवानगी देऊ शकते.',
    'मंजुरीशिवाय गैरहजर दिवस "विनापरवानगी गैरहजेरी – प्रत्यक्ष 1, नोंद 2" असा दिसतो.',
    'Menu → रजा व हजेरी नियम: मराठी आणि English मध्ये नियम. रोज हजेरी तपासा.',
  ]),
  News(69, '25-12-2026', [
    'Leave, Regularization and a punch from outside: a question and its answer can be of any length – there is no 300-letter limit any more, and your lines are kept.',
    'Approvals: a long message shows its beginning on the card – "Read all" opens the whole of it.',
  ], [
    'Leave, Regularization आणि बाहेरून punch: प्रश्न आणि उत्तर कितीही मोठे लिहिता येते – 300 अक्षरांची मर्यादा काढली. तुम्ही लिहिलेल्या ओळी तशाच राहतात.',
    'Approvals: मोठा message card वर थोडा दिसतो – "पूर्ण वाचा" दाबले की पूर्ण दिसतो.',
  ]),
  News(68, '25-12-2026', [
    'Opening the app: on a phone that cannot read its saved sign-in, the app stayed at "Preparing your workspace 5%". Now the sign-in page opens after a few seconds.',
  ], [
    'App उघडताना: phone ला जतन केलेला sign-in वाचता आला नाही तर app "Preparing your workspace 5%" वरच अडकत होते. आता काही सेकंदांत sign-in चे page उघडते.',
  ]),
  News(67, '24-12-2026', [
    'Attendance: when the phone has no internet, the page says so at once and refreshes by itself when the internet is back. IN / OUT is still your own press.',
    'Pending Log Book: All · Own · Rental in the list. Its print shows the diesel given in the same period.',
    'Monthly Diesel & Average: KM / Hrs once in its own column, the date under each reading.',
    'Log Book, own machinery: no reason is asked for the opening reading while the days before it are not entered yet.',
    'Smart Onboarding: the project is ready by itself.',
    'Privacy: "Delete my account…" sends a request – nothing is deleted at once.',
  ], [
    'हजेरी: phone वर internet नसेल तर page लगेच सांगते आणि internet आले की आपोआप ताजे होते. IN / OUT मात्र तुम्हीच दाबायचे.',
    'Pending Log Book: यादीत All · Own · Rental. Print मध्ये त्याच काळात दिलेले diesel दिसते.',
    'Monthly Diesel & Average: KM / Hrs एकदाच वेगळ्या column मध्ये, प्रत्येक reading खाली तारीख.',
    'Log Book, own machinery: आधीच्या दिवसांच्या नोंदी बाकी असतील तर opening reading चे कारण विचारले जात नाही.',
    'Smart Onboarding: project आपोआप भरलेला असतो.',
    'Privacy: "Delete my account…" ने विनंती जाते – लगेच काही delete होत नाही.',
  ]),
  News(66, '23-12-2026', [
    'Diesel Issue and Transfer: when the stock is not enough, the entry is not saved. Enter the Transfer or the Inward of that date first, then the issue. Nothing is kept as "Stock short" any more.',
  ], [
    'Diesel Issue आणि Transfer: stock पुरेसा नसेल तर entry save होत नाही. आधी त्या तारखेची Transfer किंवा Inward entry करा, मग issue. आता काहीही "Stock short" म्हणून थांबवून ठेवले जात नाही.',
  ]),
  News(65, '23-12-2026', [
    'HR Home: the Quick actions stand at once when the app opens; what waits is counted a moment later. The Salary page is ready sooner.',
    'A CNG fill: the app says that no stock of CNG is kept – it is saved straight away.',
  ], [
    'HR Home: app उघडताच Quick actions लगेच दिसतात; किती बाकी आहे ते क्षणात मोजले जाते. Salary चे page लवकर तयार असते.',
    'CNG भरल्यावर: CNG चा stock ठेवला जात नाही असे app सांगते – entry लगेच save होते.',
  ]),
  News(64, '23-12-2026', [
    'Smart Onboarding is on ONE screen: the papers as cards (what Lion read, "Matches" or "Send back"), his work, his salary and one button at the foot that says what is still to do.',
    'IN / OUT without a camera: when HR switched your camera off for some days, IN / OUT is marked by your place only – no selfie. On the day after, the selfie is asked again by itself.',
    'The categories of employees are the company\'s own list – a new one is offered in the forms at once.',
  ], [
    'Smart Onboarding एकाच screen वर: कागदपत्रांचे cards (Lion ने काय वाचले, "Matches" किंवा "Send back"), त्याचे काम, पगार आणि खाली एकच button – काय राहिले ते तोच सांगतो.',
    'Camera शिवाय IN / OUT: HR ने काही दिवसांसाठी तुमचा camera बंद केला असेल तर IN / OUT फक्त तुमच्या जागेवरून लागते – selfie नाही. दुसऱ्या दिवशी selfie आपोआप परत मागितला जातो.',
    'कर्मचाऱ्यांच्या categories आता कंपनीची स्वतःची यादी – नवीन category लगेच forms मध्ये दिसते.',
  ]),
  News(63, '22-12-2026', [
    'Machinery Billing: "Contractor\'s invoice" – type his Invoice No, date, Basic, CGST and SGST. The bill stays as the Log Book and the BOQ make it; when his invoice is more, the difference with its GST is taken off after GST and TDS as the Excess Debit (X), by its own Debit Note. When it is less, the bill is not submitted.',
  ], [
    'Machinery Billing: "Contractor\'s invoice" – त्याचा Invoice No, तारीख, Basic, CGST आणि SGST टाका. Bill Log Book आणि BOQ वरून बनते तसेच राहते; त्याचे invoice जास्त असेल तर फरक त्याच्या GST सह GST आणि TDS नंतर Excess Debit (X) म्हणून वेगळ्या Debit Note ने कापला जातो. कमी असेल तर bill submit होत नाही.',
  ]),
  News(62, '22-12-2026', [
    'Edit Log Book: every time of an entry by Time is shown in its own boxes and changed on its own – the times of a split too. "+ Time" adds another time, × takes one away; the Break box is the break typed.',
  ], [
    'Edit Log Book: Time ने भरलेल्या नोंदीची प्रत्येक वेळ स्वतःच्या boxes मध्ये दिसते आणि वेगळी बदलता येते – split च्या वेळाही. "+ Time" ने आणखी वेळ, × ने वेळ काढता येते; Break box मध्ये फक्त टाकलेला break.',
  ]),
  News(61, '22-12-2026', [
    'Asset Master: "Minimum First Hour Billing" – each machinery its own ON / OFF. ON: a work with a First Hour rate in its BOQ, 1 to 60 minutes in a day, is billed as its full first hour; above 60 minutes as before.',
    'The bill and the Log Book say it: the days billed their first hour, the actual and the billable hours, the first hour and after it.',
    'Log Book: another work of a day already saved (the same machinery, another time) has no "already saved" line any more – only "Work 2 of this day"; it is saved into that day as before.',
  ], [
    'Asset Master: "Minimum First Hour Billing" – प्रत्येक machinery चे स्वतःचे ON / OFF. ON: BOQ मध्ये First Hour rate असलेले काम दिवसात 1 ते 60 मिनिटे झाले तर पूर्ण पहिल्या तासाचे bill होते; 60 मिनिटांपेक्षा जास्त – आधीसारखेच.',
    'Bill आणि Log Book मध्ये दिसते: कोणत्या दिवशी पहिल्या तासाचे bill झाले, Actual आणि Billable तास, पहिला तास आणि त्यानंतरचे तास.',
    'Log Book: आधीच save झालेल्या दिवसाचे दुसरे काम (तीच machinery, दुसरी वेळ) – आता "already saved" ची ओळ येत नाही, फक्त "Work 2 of this day"; ते आधीसारखेच त्या दिवसात save होते.',
  ]),
  News(60, '18-12-2026', [
    'Leave and Regularization: three tabs – Waiting, Approved, Rejected. The Ledger and Rules tabs are gone.',
    'You can delete your own approved leave or request to set a day right while its month is open; the HR office can delete them too, with the reason.',
    'Papers show at once on the request – touch one to open it full screen in the app.',
    'Approving: the question and the answer, Reject · Ask · Approve in one row, and his attendance of this month first (back up to 3 months).',
  ], [
    'रजा आणि Regularization: तीन tab – प्रलंबित, मंजूर, नाकारले. Ledger आणि Rules tab काढले.',
    'तुमची मंजूर रजा किंवा मंजूर regularization महिना open असेपर्यंत तुम्ही Delete करू शकता; HR office पण कारण लिहून Delete करू शकते.',
    'अर्जासोबतचे कागद लगेच दिसतात – touch केले की app मध्येच पूर्ण screen वर उघडतात.',
    'मंजुरी देताना: प्रश्न-उत्तर, नाकारा · विचारा · मंजूर करा एका ओळीत, आणि आधी या महिन्याची हजेरी (मागे 3 महिन्यांपर्यंत).',
  ]),
  News(59, '18-12-2026', [
    'Punch from outside: the person who decides it can send it back with a question – your answer goes from My Requests; it keeps waiting until it is approved or refused.',
    'You are told whom your punch from outside waits for, and when it is approved (it counts) or refused (it does not count – with the reason).',
  ], [
    'बाहेरून punch: तो मंजूर करणारी व्यक्ती प्रश्न विचारून परत पाठवू शकते – तुमचे उत्तर My Requests मधून जाते; मंजूर किंवा नामंजूर होईपर्यंत तो थांबलेला राहतो.',
    'तुमचा बाहेरचा punch कोणाकडे थांबलेला आहे, आणि तो मंजूर झाला (हजेरी लागते) की नामंजूर (हजेरी लागत नाही – कारणासह) हे तुम्हाला कळवले जाते.',
  ]),
  News(58, '18-12-2026', [
    'Approvals: "Approved" and "Rejected" now show what you decided – leave, a day set right and the other requests – with when, as which step and where each one stands now. The ones you decided before are there too.',
  ], [
    'Approvals: "Approved" आणि "Rejected" मध्ये आता तुम्ही घेतलेले निर्णय दिसतात – leave, दिवस दुरुस्ती आणि इतर request – कधी, कोणत्या step म्हणून आणि आता ते कुठे आहे. आधी घेतलेले निर्णयही दिसतात.',
  ]),
  News(57, '18-12-2026', [
    'Attendance: when HR is very busy, your IN / OUT is sent again by itself – it is marked once, never twice. "HR is busy – sending again" shows while it tries.',
    'HR Home opens faster: its parts come in one request.',
  ], [
    'हजेरी: HR खूप व्यस्त असेल तर तुमचे IN / OUT आपोआप पुन्हा पाठवले जाते – हजेरी एकदाच लागते, कधीही दोनदा नाही. प्रयत्न चालू असताना "HR व्यस्त आहे – पुन्हा पाठवत आहे" दिसते.',
    'HR Home लवकर उघडते: त्याचे सगळे भाग एकाच request मध्ये येतात.',
  ]),
  News(56, '18-12-2026', [
    'My Requests and Approvals: each step says what it is – "Verification + Final approval" when one person does both at once, "Final approval" for the last one.',
    'The people who are only told at the end (for information) are shown as the last line – nothing waits for them.',
  ], [
    'माझ्या विनंत्या आणि Approvals: प्रत्येक पायरी ती काय आहे ते सांगते – एकच व्यक्ती दोन्ही एकदम करत असेल तर "Verification + अंतिम मंजुरी", शेवटच्या पायरीला "अंतिम मंजुरी".',
    'ज्यांना फक्त शेवटी कळवले जाते (माहितीसाठी) ते शेवटच्या ओळीत दिसतात – त्यांच्यासाठी काहीही थांबत नाही.',
  ]),
  News(55, '17-12-2026', [
    'The app opens faster – an HR site opens at once with what was read last time, and the rest comes behind.',
    'Leave: "Apply" works at once – the balance is updated when the server answers.',
    'HR works faster: your HR sign-in is renewed in the background – nothing waits for it.',
    'Leave, Set a day right and a punch from outside: when nobody is set to approve them on your site, the app says so – "contact the HR office" – instead of a form.',
  ], [
    'App लवकर उघडते – HR ची site मागच्या वेळी वाचलेल्या माहितीसह लगेच उघडते, बाकी मागून येते.',
    'रजा: "अर्ज" लगेच चालतो – server चे उत्तर आल्यावर शिल्लक अद्ययावत होते.',
    'HR जलद चालते: तुमचे HR sign-in मागच्या मागे नवे होते – त्यासाठी काहीही थांबत नाही.',
    'रजा, दिवस दुरुस्ती आणि बाहेरून punch: तुमच्या site वर approve करणारे कोणी set नसेल तर app तसे सांगते – "HR office शी संपर्क करा" – form ऐवजी.',
  ]),
  News(54, '17-12-2026', [
    'Salary opens at once – your salary is ready when you open HR, and is read again behind.',
    'My salary – TDS says why: "Not applicable" when the company has it off, "Not set by HR yet" when HR has not set the income-tax rules, ₹ 0 with "Nothing due this month" when nothing is due.',
    'Notifications: swipe one left or right to clear it, or press ✕. One that asks for your action is asked first. "Clear all" clears every one – the work itself stays in Approvals.',
    'Approvals: a leave shows "Papers" – the people who approve it can open the papers that came with it.',
  ], [
    'पगार लगेच उघडतो – HR उघडताच तुमचा पगार तयार असतो, आणि मागून पुन्हा वाचला जातो.',
    'माझा पगार – TDS कारण सांगतो: कंपनीने बंद केले असेल तर "लागू नाही", HR ने income-tax चे नियम set केले नसतील तर "HR ने अजून set केले नाही", काही कापायचे नसेल तर ₹ 0 आणि "या महिन्यात काही कापले जात नाही".',
    'सूचना: एखादी डावीकडे किंवा उजवीकडे सरकवा, किंवा ✕ दाबा – ती निघून जाते. तुमची कृती हवी असलेली सूचना काढताना आधी विचारले जाते. "सगळ्या काढा" ने सगळ्या जातात – काम Approvals मध्ये राहते.',
    'Approvals: रजेवर "कागद" दिसतात – मंजूर करणारे त्यासोबत आलेले कागद उघडू शकतात.',
  ]),
  News(53, '17-12-2026', [
    'My documents: "Not available" is now also under "You can also add" – for a paper you do not have (never Aadhaar, the bank paper or your photo). You can Undo it.',
  ], [
    'माझी कागदपत्रे: "उपलब्ध नाही" आता "हेही जोडू शकता" मध्येही – तुमच्याकडे नसलेल्या कागदासाठी (आधार, बँकेचा कागद आणि फोटो सोडून). रद्दही करता येते.',
  ]),
  News(52, '17-12-2026', [
    'My salary in one card, top to bottom: CTC, the company\'s PF and ESIC out of it, your Gross salary (Basic, HRA …), the Deductions (PF, ESIC, Professional Tax, TDS – "Not applicable" when it is not yours), and Net in hand.',
    'Salary: the card on top says Net in hand, the days paid, Gross and Deductions – press "See how" for the card.',
  ], [
    'माझा पगार एकाच card मध्ये, वरून खाली: CTC, त्यातून कंपनीचा PF आणि ESIC, तुमचा Gross पगार (Basic, HRA …), कपात (PF, ESIC, Professional Tax, TDS – तुम्हाला लागू नसेल तर "लागू नाही"), आणि हातात येणारा पगार.',
    'पगार: वरचे card हातात येणारा पगार, पगारी दिवस, Gross आणि कपात सांगते – card साठी "कसा मोजला" दाबा.',
  ]),
  News(51, '17-12-2026', [
    'Cannot be marked: press the grey circle – it says every reason with what to do. Your record not complete: "Fill now". Tied to another phone or no work place: "Tell HR" – the HR office is told at once.',
    'The bell: one Notifications page – "Clear" on each one, "Clear all" (the work that waits for you stays), and "History" keeps what you cleared. Press a notification – its own page opens.',
    'Salary: "Salary slip" is now "Salary" – this month\'s salary so far on top, then your slips. Attendance and its PDF show your attendance only, as before.',
    'Home: "This week" is gone – your month is on Attendance.',
  ], [
    'हजेरी लागत नाही: राखाडी वर्तुळ दाबा – प्रत्येक कारण आणि काय करायचे ते सांगते. माहिती अपूर्ण: "आता भरा". दुसऱ्या phone ला बांधलेली किंवा work place नाही: "HR ला कळवा" – HR office ला लगेच कळते.',
    'घंटी: एकच सूचना पान – प्रत्येकावर "काढा", "सगळ्या काढा" (तुमच्यासाठी बाकी असलेले काम राहते), आणि काढलेल्या "History" मध्ये राहतात. सूचना दाबा – तिचे पान उघडते.',
    'पगार: "Salary slip" आता "पगार" – वर या महिन्याचा आतापर्यंतचा पगार, खाली पावत्या. Attendance आणि त्याची PDF फक्त हजेरी दाखवतात, आधीसारखी.',
    'Home: "हा आठवडा" काढला – तुमचा महिना Attendance मध्ये आहे.',
  ]),
  News(50, '17-12-2026', [
    'My documents: a paper you do not have – press "Not available" under it and write why (every paper but Aadhaar, the bank paper and your photo). It counts as done and HR sees it; "Undo" if you get it later.',
  ], [
    'माझी कागदपत्रे: जो कागद तुमच्याकडे नाही – त्याखाली "उपलब्ध नाही" दाबा आणि कारण लिहा (Aadhaar, Bank चा कागद आणि तुमचा photo सोडून). ते पूर्ण धरले जाते आणि HR ला दिसते; नंतर मिळाला तर "रद्द करा".',
  ]),
  News(49, '17-12-2026', [
    'Monthly Diesel & Average: the cards on top are filters now – press Bad, More diesel, Good, Check reading or No status to see only those machinery; press it again or "Show all" for all.',
    'Every view is in parts – Bad first, then More diesel, Good, Very good, Check reading, No status – the highest % first. The table, Print, Excel and the PDF show the same machinery in the same order.',
    'Share: the PDF straight to WhatsApp, or a WhatsApp message in the same parts, or Download PDF – only what is shown.',
  ], [
    'Monthly Diesel & Average: वरची cards आता filter आहेत – Bad, More diesel, Good, Check reading किंवा No status दाबा, फक्त तीच machinery दिसतील; पुन्हा दाबा किंवा "Show all" – सगळी.',
    'प्रत्येक view भागांमध्ये – आधी Bad, मग More diesel, Good, Very good, Check reading, No status – जास्त % आधी. Table, Print, Excel आणि PDF मध्ये तीच machinery त्याच क्रमाने.',
    'Share: PDF थेट WhatsApp वर, किंवा त्याच भागांमधला WhatsApp message, किंवा Download PDF – फक्त जे दिसते तेच.',
  ]),
  News(48, '17-12-2026', [
    'My salary: a fixed charge of the salary (Other Charges) is now shown on its own – "Taken from pay" is only PF, ESIC, Professional Tax, an advance and such.',
    'Attendance → Download PDF: your salary of the month is on the sheet too, beside the Summary – gross, paid days, earned, taken from pay, fixed charges and in hand.',
  ], [
    'My salary: पगाराचा ठराविक charge (Other Charges) आता वेगळा दिसतो – "Taken from pay" मध्ये फक्त PF, ESIC, Professional Tax, advance असे.',
    'हजेरी → Download PDF: त्या महिन्याचा तुमचा पगारही आता PDF मध्ये, Summary शेजारी – gross, पगारी दिवस, कमावलेला, कापलेला, ठराविक charges आणि हातात.',
  ]),
  News(47, '16-12-2026', [
    'Attendance: your salary of the month is now on top of the attendance card – what comes in hand so far, the days paid and what you earned (subject to final approval).',
    'Press it for "My salary": your paid days, how your earned came (a month\'s gross ÷ the month\'s days × the days paid), what is taken from your pay – PF, ESIC, Professional Tax, Other Charges, a salary advance, only what applies to you – and what the company pays for you (employer PF and ESIC).',
  ], [
    'Attendance: या महिन्याचा तुमचा पगार आता हजेरीच्या card वरच – आतापर्यंत हातात किती, पगारी दिवस आणि कमावलेला (अंतिम मंजुरीच्या अधीन).',
    'तो दाबा – "My salary": तुमचे पगारी दिवस, कमावलेला पगार कसा आला (महिन्याचा gross ÷ महिन्याचे दिवस × पगारी दिवस), पगारातून काय कापले – PF, ESIC, Professional Tax, Other Charges, पगार advance, जे लागू आहे तेच – आणि कंपनी तुमच्यासाठी काय भरते (employer PF आणि ESIC).',
  ]),
  News(46, '16-12-2026', [
    'Attendance "Cannot be marked" because your record is not complete? Press the circle on HR Home (or "Complete it now" on Attendance), choose your date of birth and press Submit – you can punch in at once. A missing mobile number or e-mail is taken from your sign-in.',
  ], [
    'तुमची माहिती अपूर्ण असल्यामुळे हजेरी "लावता येत नाही"? HR Home वरचे वर्तुळ दाबा (किंवा Attendance मध्ये "आता पूर्ण करा"), तुमची जन्मतारीख निवडा आणि Submit दाबा – लगेच Punch in करता येईल. Mobile नंबर किंवा e-mail नसेल तर तुमच्या sign-in चा घेतला जातो.',
  ]),
  News(45, '16-12-2026', [
    'My Team: a person\'s three dots → "Change reporting person" – search anybody of the company, choose and confirm; no approval. He leaves your My Team at once and is in the new person\'s; both are told.',
    'Attendance: "My salary – this month so far" on top – what comes in hand for the days paid so far, with PF, ESIC and Professional Tax; "How it is counted" shows the whole working.',
    'The attendance PDF has no IN and OUT times any more – the date, day, work place, status and late stay.',
  ], [
    'My Team: व्यक्तीचे तीन ठिपके → "Reporting person बदला" – कंपनीतील कोणालाही शोधा, निवडा आणि confirm करा; approval लागत नाही. तो तुमच्या My Team मधून लगेच जातो आणि नवीन व्यक्तीच्या My Team मध्ये येतो; दोघांना कळवले जाते.',
    'Attendance: वर "माझा पगार – आतापर्यंत" – आतापर्यंतच्या पगारी दिवसांचे हातात येणारे पैसे, PF, ESIC आणि Professional Tax सह; "कसा मोजला" मध्ये पूर्ण हिशोब.',
    'हजेरीच्या PDF मध्ये आता IN आणि OUT वेळ नाही – तारीख, वार, work place, status आणि उशीर तसेच.',
  ]),
  News(44, '16-12-2026', [
    'Overtime as its From – To – on a ticked car\'s KM entry press "+ Overtime" and pick only its From and To (past midnight counts: 22:00 – 02:00 = 4 hours); the hours and the BOQ\'s Over time box fill by themselves. Asset Master has its Overtime rate (₹ an hour): the bill pays the overtime on a line "Overtime" at that rate where the BOQ pays no hour. Edit Log Book shows a KM row and its overtime row of before as one row.',
  ], [
    'Overtime From – To ने – tick असलेल्या गाडीच्या KM नोंदीवर "+ Overtime" दाबा आणि फक्त From व To निवडा (मध्यरात्रीनंतरही चालते: 22:00 – 02:00 = 4 तास); तास आणि BOQ चा Over time box आपोआप भरतात. Asset Master मध्ये Overtime rate (एका तासाचे ₹): ज्या दिवशी BOQ तासाने देत नाही तिथे bill "Overtime" या ओळीवर त्या दराने देते. Edit Log Book मध्ये आधीची KM ओळ आणि overtime ची ओळ एकाच ओळीत दिसते.',
  ]),
  News(43, '16-12-2026', [
    'Overtime of a car on its KM entry – tick "Overtime – Paid per hour" in its Asset Master, then type the overtime hours in the KM entry\'s "Over time" box: one entry, its km and its overtime together. The bill pays them at the BOQ\'s per-hour rate.',
  ], [
    'गाडीचा overtime KM नोंदीतच – Asset Master मध्ये "Overtime – Paid per hour" tick करा, मग KM नोंदीच्या "Over time" box मध्ये overtime चे तास टाका: एकच नोंद, km आणि overtime दोन्ही. Bill BOQ च्या per hour rate ने देते.',
  ]),
  News(42, '16-12-2026', [
    'App Links – if this phone does not open ERP links and QR codes in Sketchline Lion, the app asks once ("Enable App Links") and opens the right Android settings page. "Not Now" is kept for a day; nothing else stops.',
  ], [
    'App Links – हा phone ERP च्या links आणि QR codes Sketchline Lion मध्ये उघडत नसेल तर app एकदा विचारते ("App Links चालू करा") आणि Android चे योग्य settings पान उघडते. "आत्ता नाही" दाबले तर एक दिवस विचारत नाही; बाकी काहीही थांबत नाही.',
  ]),
  News(41, '15-12-2026', [
    'Live – what someone saves on the web or on another phone now shows on your screen by itself, at once: no need to pull down or open the page again. What you are typing is never touched.',
  ], [
    'Live – web वर किंवा दुसऱ्या phone वर कोणी save केले की ते तुमच्या screen वर लगेच आपोआप दिसते: खाली ओढायची किंवा पान पुन्हा उघडायची गरज नाही. तुम्ही जे type करत आहात त्याला हात लागत नाही.',
  ]),
  News(40, '15-12-2026', [
    'Lion Meet – screen sharing in a call: your screen (Android) or the other person\'s screen is shown at once, in a voice call too – the call no longer goes "Reconnecting". The other person\'s screen is shown whole; pinch to zoom.',
    'Lion Meet – the camera can be turned on in a voice call, and "camera off" now really stops your picture.',
    'Lion Meet – a picture sent from the computer now appears on the phone.',
  ], [
    'Lion Meet – call मध्ये screen share: तुमची (Android) किंवा समोरच्याची screen लगेच दिसते, voice call मध्ये सुद्धा – call आता "Reconnecting" होत नाही. समोरच्याची screen पूर्ण दिसते; दोन बोटांनी zoom करता येते.',
    'Lion Meet – voice call मध्ये camera चालू करता येतो, आणि "camera off" केल्यावर तुमचे चित्र खरोखर थांबते.',
    'Lion Meet – computer वरून आलेले चित्र आता phone वर दिसते.',
  ]),
  News(39, '15-12-2026', [
    'Log Book – a car on KM whose BOQ pays Over time per hour: its overtime can be entered by Time (From – To) on the same day as its KM – as a second entry or a second row. Both are saved as ONE entry: the KM from the KM row, the hours from the Time row (they go to Over time in the bill). Time need not be ticked in Asset Master.',
  ], [
    'Log Book – KM वर चालणारी गाडी जिच्या BOQ मध्ये Over time तासावर आहे: तिचा overtime त्याच दिवशी KM सोबत Time (From – To) ने भरता येतो – दुसरी entry किंवा दुसरी ओळ म्हणून. दोन्ही एकाच entry मध्ये save होतात: KM, KM च्या ओळीतून; तास, Time च्या ओळीतून (bill मध्ये Over time ला जातात). Asset Master मध्ये Time tick करण्याची गरज नाही.',
  ]),
  News(38, '15-12-2026', [
    'The name SKETCHLINE now appears in its own lettering (Cormorant Garamond) – on the opening screen, the sign-in, the lock and the ≡ menu. Nothing else has changed.',
  ], [
    'SKETCHLINE हे नाव आता त्याच्या स्वतःच्या अक्षरशैलीत (Cormorant Garamond) दिसते – सुरुवातीच्या screen वर, sign-in, lock आणि ≡ menu मध्ये. बाकी काहीही बदललेले नाही.',
  ]),
  News(37, '15-12-2026', [
    'Send back with a question: whoever approves your leave or regularize request can ask you a question. You see it in My Requests and answer there – like a chat. Then it is approved or refused.',
    'For approvers: in Approvals and Regularization → To approve, "Send back with a question" beside Refuse and Approve; the question and the answer are shown on the request.',
  ], [
    'प्रश्न विचारून परत पाठवणे: तुमची रजा किंवा regularize मंजूर करणारी व्यक्ती तुम्हाला प्रश्न विचारू शकते. तो "माझ्या विनंत्या" मध्ये दिसतो आणि तिथेच उत्तर द्यायचे – chat सारखे. मग मंजूर किंवा नकार होतो.',
    'मंजूर करणाऱ्यांसाठी: Approvals आणि Regularization → To approve मध्ये नकार आणि मंजूर शेजारी "प्रश्न विचारून परत पाठवा"; प्रश्न आणि उत्तर विनंतीवरच दिसतात.',
  ]),
  News(36, '15-12-2026', [
    'A message such as "Saved." or "Accepted" no longer shows again on the next page – it goes at its own time.',
  ], [
    '"Saved." किंवा "Accepted" सारखा message आता पुढच्या page वर पुन्हा दिसत नाही – तो त्याच्या वेळेला जातो.',
  ]),
  News(35, '15-12-2026', [
    'My team (for whoever has people reporting to him): any day of your team – who came in, how late, where the first IN was marked, who is on leave or not in yet. Tap a person for his attendance.',
    'Before you approve a leave or a regularize request: his attendance and his requests for this month, last month, 1, 2 or 3 months, or dates you choose – day by day, with his leave balance today.',
    'LION MEET – calls inside the app: the call rings even when the app is closed, with Answer / Decline.',
    'HR Home: Quick actions are Approvals, Smart Onboarding, My Requests, Regularize and Salary slip, with bigger names (Leave stays in the bar, My documents in the ☰ menu), and the punch circle is its full size again.',
  ], [
    'माझी टीम (ज्यांना कोणी report करतात त्यांच्यासाठी): तुमच्या टीमचा कोणताही दिवस – कोण आले, किती उशिरा, पहिला IN कुठून केला, कोण रजेवर, कोण अजून आले नाही. एखाद्यावर tap केले की त्याची हजेरी.',
    'रजा किंवा regularize मंजूर करण्यापूर्वी: त्याची हजेरी आणि त्याच्या requests – हा महिना, मागचा महिना, 1, 2 किंवा 3 महिने, किंवा तुम्ही निवडलेल्या तारखा – दिवसागणिक, आजच्या रजा शिल्लकसह.',
    'LION MEET – app मधूनच call: app बंद असले तरी call वाजतो, Answer / Decline सह.',
    'HR Home: Quick actions मध्ये Approvals, Smart Onboarding, माझ्या विनंत्या, Regularize आणि पगार पावती – नावे मोठी (रजा खालच्या bar मध्ये, माझी कागदपत्रे ☰ menu मध्ये), आणि punch circle पुन्हा पूर्वीच्या size चे.',
  ]),
  News(34, '15-12-2026', [
    'Lion Ask – one Ask for the whole ERP, tried by the testers first: it knows every module and answers from your own access. In HR, "Ask Lion" comes in the ☰ menu once it is switched on for you.',
  ], [
    'Lion Ask – संपूर्ण ERP साठी एकच Ask, आधी testers साठी: ते प्रत्येक module जाणते आणि तुमच्याच access नुसार उत्तर देते. HR मध्ये, तुमच्यासाठी सुरू झाल्यावर ☰ menu मध्ये "Lion ला विचारा" येईल.',
  ]),
  News(33, '14-12-2026', [
    'HR Home: your whole name at the top, a smaller punch circle, your work locations beside a small map (they slide inside their card), and Quick actions in one line – Leave, Regularize, Documents, Salary slip – every one the same size.',
    'The bar: Home · Attendance · Leave in one pill, and a round ☰ button for the menu – My details, My documents, Company policies, your team, settings and sign out. ✕ or Back closes it.',
    'Dark mode: a quiet graphite grey with soft gold – no more blue.',
  ], [
    'HR Home: वर तुमचे पूर्ण नाव, लहान punch circle, तुमची कामाची ठिकाणं लहान map शेजारी (त्या card मध्येच slide होतात), आणि Quick actions एकाच ओळीत – रजा, Regularize, कागदपत्रे, पगार पावती – सगळी एकाच size ची.',
    'खालची bar: Home · हजेरी · रजा एका pill मध्ये, आणि menu साठी गोल ☰ button – माझी माहिती, माझी कागदपत्रे, Company policies, तुमची टीम, settings आणि sign out. ✕ किंवा Back ने बंद होते.',
    'Dark mode: निळा रंग नाही – शांत graphite grey आणि सौम्य सोनेरी.',
  ]),
  News(32, '14-12-2026', [
    'Super Admin → Sites → a site → Modules: each module ON or OFF for that site. Mechanical switched ON for a new site gets the site\'s own part in the one database by itself – no SQL. OFF keeps all its data.',
  ], [
    'Super Admin → Sites → site → Modules: प्रत्येक module त्या site साठी ON किंवा OFF. नवीन site साठी Mechanical ON केले की त्या site चा स्वतःचा भाग एकाच database मध्ये आपोआप बनतो – SQL नाही. OFF केले तरी सगळा data सुरक्षित राहतो.',
  ]),
  News(31, '14-12-2026', [
    'Asset Master: the On site from / to dates start empty – every machinery is listed until you choose dates.',
  ], [
    'Asset Master: On site from / to च्या तारखा रिकाम्या उघडतात – तारखा निवडेपर्यंत सगळी machinery दिसते.',
  ]),
  News(30, '14-12-2026', [
    'A report printed or saved as PDF: its heading – the company, the site, the title and the dates – is at the top of every page, and a row of a table is never cut over two pages.',
  ], [
    'Print किंवा PDF केलेला report: त्याचे heading – company, site, नाव आणि तारखा – प्रत्येक page च्या वर येते, आणि table ची एकही ओळ दोन pages मध्ये कापली जात नाही.',
  ]),
  News(29, '13-12-2026', [
    'Maintenance Log Book: the lines the Store gave a vehicle (its outward register, imported on the web) show with no rate and no amount – blank, not "FOC" – and "Store" as who paid. Changing such a bill keeps them "Store".',
    'Machinery Billing: after "bill(s) verified and submitted" the screen starts fresh for the next bill – no vendor picked, last month\'s dates.',
  ], [
    'Maintenance Log Book: Store ने वाहनाला दिलेल्या वस्तू (web वर import केलेले outward register) rate आणि रक्कम शिवाय दिसतात – रिकाम्या, "FOC" नाही – आणि कोणी दिले मध्ये "Store". असे bill बदलले तरी त्या "Store" च राहतात.',
    'Machinery Billing: "bill verified and submitted" नंतर पुढच्या bill साठी screen पहिल्यापासून कोरी उघडते – कोणताही vendor निवडलेला नाही, मागच्या महिन्याच्या तारखा.',
  ]),
  News(28, '12-12-2026', [
    'Every time box now shows its time under it with AM or PM (for example 01:30 PM) – the Log Book, Edit Log Book, water tanker trips, vehicle booking and the settings.',
  ], [
    'प्रत्येक वेळेच्या box खाली आता वेळ AM / PM सह दिसते (उदा. 01:30 PM) – Log Book, Edit Log Book, tanker च्या trips, vehicle booking आणि settings.',
  ]),
  News(27, '12-12-2026', [
    'Machinery Billing: each bill now shows how it is counted, as on the bill – every machinery\'s Log Book days, each line\'s days or hours × rate = amount, then the value for GST and TDS, GST, TDS and the net payable with their working.',
  ], [
    'Machinery Billing: प्रत्येक bill आता bill वर असते तसे हिशोब दाखवते – प्रत्येक machinery चे Log Book चे दिवस, प्रत्येक ओळीचे दिवस किंवा तास × rate = रक्कम, मग GST आणि TDS ची रक्कम, GST, TDS आणि net payable त्यांच्या हिशोबासह.',
  ]),
  News(26, '12-12-2026', [
    'Vendor BOQ: a Monthly rent can count a 26-day month – "Days in a month: 26". A day is then the rent ÷ 26, and a month never pays more than the rent. Not chosen: 30 / 31 days, as before.',
  ], [
    'Vendor BOQ: Monthly भाडे 26 दिवसांच्या महिन्यावर मोजता येते – "Days in a month: 26". मग एक दिवस = भाडे ÷ 26, आणि महिन्याला भाड्यापेक्षा जास्त कधीच नाही. न निवडल्यास: 30 / 31 दिवस, पूर्वीसारखे.',
  ]),
  News(25, '11-12-2026', [
    'Smart Log Book: a vehicle is yours for your shift in HR – 30 minutes after your shift ends it leaves you by itself, ready for the next driver. "Yours until" shows the time.',
    'Its Log Book then waits for you: "Log Book pending" – press "Complete the Log Book" and close it as usual (or your supervisor puts it right).',
  ], [
    'Smart Log Book: HR मधील तुमच्या shift पुरती गाडी तुमच्याकडे – shift संपल्यानंतर 30 मिनिटांनी ती आपोआप सुटते, पुढच्या driver साठी तयार. "तुमच्याकडे" मध्ये वेळ दिसते.',
    'मग तिचे Log Book तुमच्यासाठी बाकी राहते: "Log Book बाकी" – "Log Book पूर्ण करा" दाबा आणि नेहमीसारखे बंद करा (किंवा supervisor दुरुस्त करेल).',
  ]),
  News(24, '10-12-2026', [
    'Your papers: where your HR office gave a time to upload them, the app shows only the papers still to upload and the days left – you can close it with "Later".',
    'After the last date IN / OUT stops until the papers are uploaded – it opens again at once.',
  ], [
    'तुमची कागदपत्रे: HR office ने upload साठी वेळ दिली असेल तर app फक्त अजून upload न केलेली कागदपत्रे आणि बाकी दिवस दाखवते – "Later" दाबून बंद करता येते.',
    'शेवटच्या तारखेनंतर कागदपत्रे upload होईपर्यंत IN / OUT बंद राहते – upload होताच लगेच परत सुरू होते.',
  ]),
  News(23, '09-12-2026', [
    'Regularize a day: a day can be set right until the salary of its month is paid.',
    'When your requests of a month pass the limit your HR office set, the form tells you before you send where this one goes.',
    'A site that has no Mechanical opens straight in HR – no "This site is not set up".',
  ], [
    'दिवस Regularize करा: त्या महिन्याचा पगार होईपर्यंत दिवस Regularize करता येतो.',
    'HR office ने ठेवलेल्या महिन्याच्या मर्यादेपेक्षा विनंत्या जास्त झाल्या की ही विनंती कोणाकडे जाते हे पाठवण्याआधीच form सांगतो.',
    'ज्या site ला Mechanical नाही ती थेट HR मध्ये उघडते – "This site is not set up" येत नाही.',
  ]),
  News(22, '08-12-2026', [
    'Every screen fits Android 15 and 16 and older phones alike: the page is drawn under the clock bar and the navigation bar and keeps its buttons clear of both – the gesture line or the three buttons, a notch, the keyboard, a sheet.',
    'While a screen opens for the first time it shows the shape of what is coming (soft grey cards, a list, a table) instead of a spinner; a refresh keeps what you see until the new data is there.',
    'Machinery Billing: "The party\'s own bill" – Without the debit: the bill goes on the party\'s figures and the difference comes off as "Other debit"; the party gets the same net.',
    'Vendor BOQ: a machinery can be in two BOQs at the same time for different works (Item-wise, other items); the same work needs the earlier BOQ closed first.',
  ], [
    'Android 15 आणि 16 व जुन्या फोनवर प्रत्येक screen नीट बसते: page घड्याळाच्या पट्टीखाली आणि navigation पट्टीखाली काढले जाते आणि त्याची बटणे दोन्हीपासून दूर राहतात – gesture रेषा किंवा तीन बटणे, notch, keyboard, sheet.',
    'Screen पहिल्यांदा उघडताना फिरणाऱ्या गोलाऐवजी येणाऱ्या माहितीचा आकार दिसतो (फिकट राखाडी cards, list, table); refresh करताना नवीन माहिती येईपर्यंत दिसणारी माहिती तशीच राहते.',
    'Machinery Billing: "पार्टीचे स्वतःचे बिल" – डेबिट वजा न करता: बिल पार्टीच्या आकड्यांवर, आणि फरक "Other debit" म्हणून वजा; पार्टीला तेवढीच निव्वळ रक्कम मिळते.',
    'Vendor BOQ: एकाच machinery ला एकाच वेळी दोन BOQ वेगवेगळ्या कामांसाठी (Item-wise, वेगळे items); तेच काम असेल तर आधीचा BOQ आधी बंद करावा लागतो.',
  ]),
  News(21, '07-12-2026', [
    'Login with mobile number: when the SMS comes, tap "Allow" – the code goes in by itself and you are signed in. Nothing to type.',
    '"Forgot password?" by mobile number: the code from the SMS goes into its box by itself too.',
  ], [
    'Mobile number ने login: SMS आला की "Allow" दाबा – code आपोआप भरेल आणि login होईल. काहीही टाइप करायची गरज नाही.',
    'Mobile number ने "Forgot password?": SMS मधला code सुद्धा आपोआप भरेल.',
  ]),
  News(20, '06-12-2026', [
    'Smart Onboarding, step by step: who verifies goes paper by paper, then the work, the salary and Send; who approves goes Papers, Work, Salary, Approve.',
    'Every step says where you are, what comes next and what is still left – "Next" opens only when nothing is left. "Save as draft" keeps it for later.',
    'A site with no project: add the new project right in the work step. From Approvals, a Smart Onboarding opens its steps.',
  ], [
    'Smart Onboarding, step by step: verify करणारा प्रत्येक कागद, मग काम, पगार आणि पाठवा; मंजुरी देणारा कागद, काम, पगार, मंजुरी.',
    'प्रत्येक step मध्ये तुम्ही कुठे आहात, पुढे काय आणि अजून काय बाकी आहे ते दिसते – काही बाकी नसेल तेव्हाच "पुढे" उघडते. "Save as draft" ने नंतरसाठी राहते.',
    'Site वर project नसेल तर कामाच्या step मध्येच नवीन project जोडा. Approvals मधून Smart Onboarding त्याच्या steps मध्ये उघडते.',
  ]),
  News(19, '06-12-2026', [
    'My details: fill in your own details and save them. What you do not know, the HR office fills ("Pending from HR"); bank details go to the HR office for approval.',
    'Attendance: a new "One moment" screen that shows each step, and the selfie takes only your face – nothing around it.',
    'Me is simpler: the app update is one card. Outside your work place "Slide to mark IN" is not shown.',
  ], [
    'माझी माहिती: तुमची माहिती स्वतः भरून save करा. जे माहीत नाही ते HR office भरेल ("Pending from HR"); bank details HR office कडे approval साठी जातात.',
    'हजेरी: नवीन "One moment" screen – प्रत्येक पायरी दिसते, आणि selfie मध्ये फक्त तुमचा चेहरा घेतला जातो – आजूबाजूचे काही नाही.',
    'Me सोपे झाले: app update एकाच card मध्ये. Work place च्या बाहेर "Slide to mark IN" दिसत नाही.',
  ]),
  News(18, '06-12-2026', [
    'Smart Onboarding: who starts it gives the site, department, designation and monthly CTC; the new employee only uploads his papers – Lion checks each one and says at once if a paper is wrong.',
    'Smart Onboarding for HR: paper-by-paper verification, corrections, the work details and the salary draft, then approval – in the app.',
    'Test notification: "Received" only when it really reached this phone.',
  ], [
    'Smart Onboarding: सुरू करणारा site, department, designation आणि monthly CTC देतो; नवीन employee फक्त कागदपत्रे upload करतो – Lion प्रत्येक कागद तपासतो आणि चुकीचा असेल तर लगेच सांगतो.',
    'HR साठी Smart Onboarding: कागद एकेक करून verification, दुरुस्ती, कामाची माहिती आणि पगाराचा draft, मग approval – app मध्येच.',
    'Test सूचना: खरोखर या phone वर आली तेव्हाच "Received" दाखवते.',
  ]),
  News(17, '06-12-2026', [
    'HR Home: Quick actions – Approvals, Smart Onboarding and My Requests, each only when you may use it, with what waits for you.',
    'My Requests: your leave, regularization and punches from outside in one place – where each one is, with whom, and every remark.',
    'My documents: Lion verifies a paper before it is saved – if it cannot be read you are told at once; verified papers move to "Verified". Open them inside the app, with zoom.',
  ], [
    'HR Home: Quick actions – Approvals, Smart Onboarding आणि माझ्या विनंत्या, फक्त तुम्ही वापरू शकत असाल तेव्हाच, तुमच्यासाठी काय बाकी आहे ते सोबत.',
    'माझ्या विनंत्या: तुमची रजा, regularization आणि बाहेरून punch एकाच ठिकाणी – कोणती कुठे आहे, कोणाकडे, आणि प्रत्येक शेरा.',
    'माझी कागदपत्रे: save होण्याआधी Lion कागद verify करतो – वाचता आला नाही तर लगेच सांगितले जाते; verified कागद "Verified" मध्ये जातात. App मध्येच zoom सह उघडा.',
  ]),
  News(16, '06-12-2026', [
    'Notification set-up: one step at a time and only what your phone still needs; back from a setting it moves on by itself. Later only a short reminder if something important is switched off.',
  ], [
    'सूचनांचा set-up: एका वेळी एक पायरी आणि फक्त तुमच्या phone ला जे लागते तेच; setting मधून परत आल्यावर आपोआप पुढे. नंतर काही महत्त्वाचे बंद झाले तरच छोटी आठवण.',
  ]),
  News(15, '06-12-2026', [
    'Notifications: one place for every module – approvals, tasks, reminders and updates come at once, also with the app closed or the phone locked; never twice.',
    'Notifications: the list (All, Unread, Important, Action required, Read, Archived), by module, search; a tap opens the exact entry; what waits for you is on Home.',
    'Notification settings: what this phone allows, the battery and the maker\'s own setting – with "Send test notification" and help.',
    'Updates come from Google Play – an important one may be asked for at once.',
  ], [
    'सूचना: सगळ्या modules साठी एकच जागा – मंजुरी, कामे, आठवणी आणि माहिती लगेच, app बंद असताना किंवा phone lock असताना सुद्धा; दोनदा कधीच नाही.',
    'सूचना: यादी (सर्व, न वाचलेल्या, महत्त्वाच्या, कृती हवी, वाचलेल्या, Archive), module प्रमाणे, शोध; tap केल्यावर नेमकी entry उघडते; तुमच्यासाठी बाकी असलेले Home वर.',
    'सूचनांची settings: हा phone काय परवानगी देतो, battery आणि कंपनीची स्वतःची setting – "Test सूचना पाठवा" आणि मदत.',
    'Updates Google Play कडून येतात – महत्त्वाचे update लगेच मागितले जाऊ शकते.',
  ]),
  News(14, '05-12-2026', [
    'HR: a relieved employee can rejoin – adding him again (Smart Onboarding or a new employee) asks "Rejoin him?" and brings back his own record with the new joining date.',
    'HR: phone binding can be switched ON or OFF for everybody by the Super Admin (Release phone shows which).',
  ], [
    'HR: relieve झालेला employee परत join करू शकतो – त्याला पुन्हा जोडताना (Smart Onboarding किंवा नवीन employee) "परत join करायचे?" विचारले जाते आणि नवीन joining date सह त्याचाच record परत येतो.',
    'HR: phone binding सगळ्यांसाठी ON / OFF – Super Admin करू शकतो (Phone release मध्ये दिसते).',
  ]),
  News(13, '05-12-2026', [
    'Changing site: if a site takes longer than 8 seconds to open, the screen says so and "Back to sites" takes you back – the app never stays stuck on the opening screen.',
    'A mobile number box takes 10 digits – an 11th digit is not taken.',
    'You stay signed in until you sign out – at most 30 days, then sign in once again.',
  ], [
    'Site बदलताना: site उघडायला 8 सेकंदांपेक्षा जास्त वेळ लागला तर screen तसे सांगते आणि "Sites ची यादी" ने परत जाता येते – app उघडण्याच्या screen वर अडकून राहत नाही.',
    'मोबाइल नंबरमध्ये 10 अंकच – 11 वा अंक घेतला जात नाही.',
    'Sign out करेपर्यंत sign in राहते – जास्तीत जास्त 30 दिवस, मग पुन्हा एकदा sign in.',
  ]),
  News(12, '05-12-2026', [
    'Sign in with your mobile number and the one-time code by SMS – it is now the first way in. "Use email and password" is one tap away (password or e-mail code). Forgot your password? Your mobile number works there too.',
  ], [
    'आता मोबाइल नंबर आणि SMS ने आलेल्या one-time code ने sign in – हाच पहिला मार्ग. "Use email and password" एका tap वर (password किंवा e-mail code). Password विसरलात? तिथेही मोबाइल नंबर चालतो.',
  ]),
  News(11, '05-12-2026', [
    'Login with mobile number: on the sign-in, under "Sign in", a 6-digit code comes by SMS to the mobile number registered for you. Email and password stay as they are.',
  ], [
    'मोबाइल नंबरने login: sign-in वर "Sign in" खाली – तुमच्यासाठी नोंदलेल्या मोबाइल नंबरवर SMS ने 6 अंकी code येईल. Email आणि password पूर्वीसारखेच राहतील.',
  ]),
  News(10, '05-12-2026', [
    'LION checks your Aadhaar, PAN and bank papers. If one is missing or not right you get ONE warning; after that IN / OUT stops until they are right. Tap "Upload documents" – LION reads a paper as soon as you attach it.',
  ], [
    'LION तुमचे आधार, PAN आणि बँकेचे कागद तपासतो. एखादा नसेल किंवा बरोबर नसेल तर एकदाच सूचना मिळेल; नंतर ते बरोबर होईपर्यंत IN / OUT बंद राहील. "कागदपत्रे upload करा" दाबा – कागद जोडताच LION तो वाचतो.',
  ]),
  News(9, '05-12-2026', [
    'A module the Super Admin takes offline leaves the app when you come back to it; made live again, it comes back.',
  ], [
    'Super Admin ने offline केलेले module, app परत उघडल्यावर दिसत नाही; परत live केले की परत दिसते.',
  ]),
  News(8, '05-12-2026', [
    'Smart Onboarding: "Welcome sent" only when the e-mail really went. If the Portal refuses or the e-mail fails, you see why in red – nothing is left waiting.',
  ], [
    'Smart Onboarding: e-mail खरोखर गेला तरच "Welcome पाठवले" दिसेल. Portal ने नाकारले किंवा e-mail गेला नाही तर कारण लाल रंगात दिसेल – काहीही अडकून राहणार नाही.',
  ]),
  News(7, '05-12-2026', [
    'Smart Onboarding: a new employee joins from his phone – he signs in with a one-time code, takes photos of his papers (LION reads them and fills his form), chooses his site, project, department and designation and sends it; HR checks and approves.',
    'For HR: Me → Smart Onboarding – onboard an employee with a name, a mobile and an e-mail; check his papers beside what LION read; approve, or send one paper back.',
  ], [
    'Smart Onboarding: नवीन employee स्वतः phone वरून join होतो – one-time code ने sign in, कागदपत्रांचे photo (LION वाचून form भरतो), site, project, department, designation निवडून पाठवतो; HR तपासून मंजूर करते.',
    'HR साठी: Me → Smart Onboarding – नाव, mobile, e-mail देऊन employee onboard करा; LION ने वाचलेल्या माहितीसह कागदपत्रे तपासा; मंजूर करा किंवा एक कागद परत पाठवा.',
  ]),
  News(6, '04-12-2026', [
    'A site is shown by its short name (VTR) wherever the app showed its code (S1) – the name the Super Admin sets in the Portal.',
  ], [
    'App मध्ये जिथे site चा code (S1) दिसत होता तिथे आता तिचे छोटे नाव (VTR) दिसते – Super Admin ने Portal मध्ये ठेवलेले नाव.',
  ]),
  News(5, '04-12-2026', [
    'Your company\'s logo is shown whole on Home and on the site screen – sized for every phone, a folded phone, a tablet and a computer.',
    'Home: the module tiles fit a small or folded phone, and do not stretch on a wide screen.',
    'Monthly Diesel & Average report: a reading to be looked at is shown under its Total, with a "Reading check" table.',
  ], [
    'तुमच्या company चा logo Home आणि site च्या screen वर पूर्ण दिसतो – प्रत्येक phone, folded phone, tablet आणि computer च्या size नुसार.',
    'Home: modules च्या tiles लहान किंवा folded phone वर बसतात, आणि मोठ्या screen वर ताणल्या जात नाहीत.',
    'Monthly Diesel & Average report: तपासायचे reading त्याच्या Total खाली दिसते, "Reading check" table सह.',
  ]),
  News(4, '04-12-2026', [
    'Security: the app lock stays closed when its setting cannot be read – your Sketchline password opens it.',
    'Security: wrong PIN tries are remembered when the app is closed and opened.',
    'Security: HR information kept on this phone is encrypted, and is removed when you sign out. A punch not sent yet is never removed.',
  ], [
    'सुरक्षा: App lock ची setting वाचता आली नाही तर app बंदच राहते – तुमच्या Sketchline password ने उघडते.',
    'सुरक्षा: चुकीच्या PIN चे प्रयत्न app बंद करून उघडले तरी लक्षात राहतात.',
    'सुरक्षा: या phone वर ठेवलेली HR माहिती encrypted आहे आणि sign out केल्यावर काढली जाते. न पाठवलेला punch कधीच काढला जात नाही.',
  ]),
  News(3, '04-12-2026', [
    'Leave and "Regularize a day": you see every step of the approval and WHO it waits for, by name.',
    'HR → Approvals: the requests whose step waits for you – approve or refuse right there.',
    'An alert in the app at every step: when it reaches you, when it moves on, when it is approved or refused.',
  ], [
    'रजा आणि "दिवस Regularize": मंजुरीची प्रत्येक step आणि ती कोणाकडे थांबली आहे ते नावासह दिसते.',
    'HR → Approvals: तुमच्याकडे थांबलेल्या requests – तिथेच मंजूर किंवा नकार.',
    'प्रत्येक step ला app मध्ये alert: तुमच्याकडे आली, पुढे गेली, मंजूर झाली किंवा नाकारली.',
  ]),
  News(2, '03-12-2026', [
    'Regularize a day: IN and OUT are chosen on a slide – hour, minute, AM / PM. No clock to tap.',
    'A day marked "Absent by order" shows who ordered it and why.',
    '"Last update" in My profile: what came with each update.',
  ], [
    'दिवस Regularize: IN आणि OUT ची वेळ slide वर निवडा – तास, मिनिट, AM / PM. घड्याळावर tap नाही.',
    '"Absent by order" लावलेल्या दिवशी कोणी आणि का सांगितले ते दिसते.',
    'My profile मध्ये "शेवटचे update": प्रत्येक update मध्ये काय आले.',
  ]),
  News(1, '02-12-2026', [
    'Smart Log Book: a vehicle taken by mistake can be left (it asks first).',
    'HR: total hours are no longer shown.',
  ], [
    'Smart Log Book: चुकून घेतलेले वाहन सोडता येते (आधी विचारते).',
    'HR: एकूण तास आता दाखवले जात नाहीत.',
  ]),
];

/// (24-12-2026) What is told on THIS phone: an iPhone leaves out the lines that speak of the Android app (its shop, its settings pages) and
/// an entry that has nothing else. Everywhere else: the whole list.
List<News> get newsList {
  if (!onIphone()) return kNews;
  if (_iphone != null) return _iphone!;
  List<String> clean(List<String> l) => [for (final x in l) if (!androidWords.hasMatch(x)) x];
  return _iphone = [
    for (final n in kNews)
      if (clean(n.en).isNotEmpty && clean(n.mr).isNotEmpty) News(n.id, n.day, clean(n.en), clean(n.mr)),
  ];
}

List<News>? _iphone;

const kNewsSeen = 'news_seen';
bool _newsAsked = false;
String _t(String en, String mr) => Lang.i.pair(en, mr);
List<String> _lines(News n) => Lang.i.code == 'mr' ? n.mr : n.en;

/// At an opening: the newest entry not shown on this phone yet, once. [force]: the tests.
Future<void> offerNews(BuildContext context, Keep keep, {bool force = false}) async {
  if (_newsAsked && !force) return;
  _newsAsked = true;
  try {
    final seen = int.tryParse(await keep.read(kNewsSeen) ?? '');
    final top = newsList.first;
    if (seen != null && seen >= top.id) return;
    await keep.write(kNewsSeen, '${top.id}');
    if (onIphone() && seen == null) return; // (24-12-2026) an iPhone's first opening: nothing was "updated" yet
    // where the app does not know its own version (the tests) nothing is shown
    if (apiAppTag.isEmpty && !force) return;
    if (!context.mounted) return;
    await showNews(context, top);
  } catch (_) {/* told another time */}
}

Widget _points(BuildContext context, News n) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      for (final line in _lines(n))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 7, right: 10), child: Container(width: 6, height: 6, decoration: BoxDecoration(color: C.mark, shape: BoxShape.circle))),
            Expanded(child: Text(line, style: const TextStyle(fontSize: 14, height: 1.35))),
          ]),
        ),
    ]);

/// The pop-up: what came – OK closes it.
Future<void> showNews(BuildContext context, News n) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        key: const Key('news-pop'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(_t('The app was updated', 'App update झाले'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(_t('What is new · ${n.day}', 'नवीन काय · ${n.day}'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Theme.of(c).hintColor)),
        ]),
        content: SingleChildScrollView(child: _points(c, n)),
        actions: [
          FilledButton(key: const Key('news-ok'), style: FilledButton.styleFrom(minimumSize: const Size(110, 46)), onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );

/// "Last update": the newest entry on top, every earlier one below.
class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key});

  Widget _card(BuildContext context, News n, {required bool top}) => Container(
        key: Key('news-${n.id}'),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        decoration: BoxDecoration(
          color: fillOf(Theme.of(context).colorScheme.surface),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: top ? Theme.of(context).colorScheme.primary : Theme.of(context).dividerColor, width: top ? 1.6 : 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(top ? _t('Last update · ${n.day}', 'शेवटचे update · ${n.day}') : n.day, style: TextStyle(fontSize: top ? 16 : 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          _points(context, n),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(flexibleSpace: const BarGround(), title: Text(_t('Last update', 'शेवटचे update'))),
        body: ListView(key: const Key('news-list'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
          _card(context, newsList.first, top: true),
          if (newsList.length > 1) Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 10), child: Text(_t('Earlier updates', 'आधीचे updates'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).hintColor))),
          for (final n in newsList.skip(1)) _card(context, n, top: false),
          Padding(padding: const EdgeInsets.fromLTRB(4, 6, 4, 0), child: Text(_t('Updates come by themselves – nothing to install.', 'Updates आपोआप येतात – काही install करावे लागत नाही.'), style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor))),
        ]),
      );
}
