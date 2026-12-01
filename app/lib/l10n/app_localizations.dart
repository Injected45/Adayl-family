import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'جمعية العدايل'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In ar, this message translates to:
  /// **'نظام إدارة المشتركين والاشتراكات والصندوق'**
  String get appTagline;

  /// No description provided for @loginTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً بك'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول بحساب Google الخاص بك للمتابعة'**
  String get loginSubtitle;

  /// No description provided for @signInWithGoogle.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بحساب Google'**
  String get signInWithGoogle;

  /// No description provided for @signingIn.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تسجيل الدخول...'**
  String get signingIn;

  /// No description provided for @signInCancelled.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء تسجيل الدخول'**
  String get signInCancelled;

  /// No description provided for @googleNotConfigured.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم إعداد الدخول بحساب Google على الخادم بعد. يرجى مراجعة مسؤول النظام.'**
  String get googleNotConfigured;

  /// No description provided for @devSignIn.
  ///
  /// In ar, this message translates to:
  /// **'دخول تطويري بدون Google'**
  String get devSignIn;

  /// No description provided for @devSignInWarning.
  ///
  /// In ar, this message translates to:
  /// **'للتطوير المحلي فقط. لا يتم التحقق من الهوية، ويجب تعطيله قبل التشغيل الفعلي.'**
  String get devSignInWarning;

  /// No description provided for @devSignInEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get devSignInEmail;

  /// No description provided for @devSignInConfirm.
  ///
  /// In ar, this message translates to:
  /// **'دخول'**
  String get devSignInConfirm;

  /// No description provided for @pendingTitle.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الموافقة'**
  String get pendingTitle;

  /// No description provided for @pendingBody.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلبك إلى مسؤول النظام. ستتمكن من الدخول فور اعتماد حسابك.'**
  String get pendingBody;

  /// No description provided for @pendingSignedInAs.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الدخول باسم {email}'**
  String pendingSignedInAs(String email);

  /// No description provided for @forbiddenTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد صلاحية'**
  String get forbiddenTitle;

  /// No description provided for @forbiddenBody.
  ///
  /// In ar, this message translates to:
  /// **'ليس لديك صلاحية للوصول إلى هذه الصفحة. تواصل مع مسؤول النظام إذا كنت تعتقد أن هذا خطأ.'**
  String get forbiddenBody;

  /// No description provided for @backToHome.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى الرئيسية'**
  String get backToHome;

  /// No description provided for @suspendedTitle.
  ///
  /// In ar, this message translates to:
  /// **'الحساب موقوف'**
  String get suspendedTitle;

  /// No description provided for @suspendedBody.
  ///
  /// In ar, this message translates to:
  /// **'تم إيقاف هذا الحساب. يرجى مراجعة مسؤول النظام.'**
  String get suspendedBody;

  /// No description provided for @signOut.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get signOut;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @refreshData.
  ///
  /// In ar, this message translates to:
  /// **'تحديث البيانات'**
  String get refreshData;

  /// No description provided for @refreshedData.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث البيانات من قاعدة البيانات'**
  String get refreshedData;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get close;

  /// No description provided for @copy.
  ///
  /// In ar, this message translates to:
  /// **'نسخ'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In ar, this message translates to:
  /// **'تم النسخ'**
  String get copied;

  /// No description provided for @officialNeedsRegister.
  ///
  /// In ar, this message translates to:
  /// **'سجل العدايل فارغ — أضف المشتركين أولاً ليمكن اختيار المسؤولين منهم'**
  String get officialNeedsRegister;

  /// No description provided for @bankAccountSection.
  ///
  /// In ar, this message translates to:
  /// **'الحساب المصرفي للجمعية'**
  String get bankAccountSection;

  /// No description provided for @bankNameField.
  ///
  /// In ar, this message translates to:
  /// **'اسم المصرف'**
  String get bankNameField;

  /// No description provided for @previouslyUsed.
  ///
  /// In ar, this message translates to:
  /// **'المستعملة سابقاً'**
  String get previouslyUsed;

  /// No description provided for @bankAccountNoField.
  ///
  /// In ar, this message translates to:
  /// **'رقم الحساب'**
  String get bankAccountNoField;

  /// No description provided for @bankAccountNameField.
  ///
  /// In ar, this message translates to:
  /// **'اسم صاحب الحساب'**
  String get bankAccountNameField;

  /// No description provided for @bankAccountNotSetYet.
  ///
  /// In ar, this message translates to:
  /// **'لم تُسجَّل بيانات حساب الجمعية بعد، راجع إدارة الجمعية قبل التحويل'**
  String get bankAccountNotSetYet;

  /// Under the treasury figures in the عديل portal's المزيد sheet. A member seeing the association's money for the first time will reasonably wonder whether he is meant to act on it; the answer is no, and saying so is cheaper than letting him hunt for a button.
  ///
  /// In ar, this message translates to:
  /// **'أرقام الجمعية للاطلاع فقط — لا توجد أي عملية يمكنك إجراؤها من هنا'**
  String get treasuryReadOnlyNote;

  /// No description provided for @bankAccountNotConfigured.
  ///
  /// In ar, this message translates to:
  /// **'لم يُسجَّل الحساب المصرفي للجمعية بعد — أضفه من الإعدادات. يمكنك تسجيل الحوالة الآن، لكن الإيصال لن يذكر حساباً.'**
  String get bankAccountNotConfigured;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل...'**
  String get loading;

  /// No description provided for @errorGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ غير متوقع، يرجى المحاولة لاحقاً'**
  String get errorGeneric;

  /// No description provided for @errorSchemaMismatch.
  ///
  /// In ar, this message translates to:
  /// **'قاعدة البيانات لا تطابق هذا الإصدار من التطبيق. لن تنجح المحاولة مرة أخرى — يلزم تطبيق مخطط قاعدة البيانات.'**
  String get errorSchemaMismatch;

  /// No description provided for @errorProfileMissing.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الدخول، لكن لا يوجد سجل لهذا الحساب في قاعدة البيانات. لن تنجح المحاولة مرة أخرى — راجع إدارة الجمعية.'**
  String get errorProfileMissing;

  /// No description provided for @errorNetwork.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت'**
  String get errorNetwork;

  /// No description provided for @errorNetworkBody.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الوصول إلى الخادم. تحقق من اتصالك ثم أعد المحاولة.'**
  String get errorNetworkBody;

  /// No description provided for @errorTimeout.
  ///
  /// In ar, this message translates to:
  /// **'انتهت مهلة الاتصال بالخادم'**
  String get errorTimeout;

  /// No description provided for @offlineBanner.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت'**
  String get offlineBanner;

  /// The screen, from the outside. It was «المجلس» — the word a Libyan association uses for where its people sit — but the screen holds TWO rooms now, and a name that describes one of them cannot also name the container. «المحادثات» is the container; «محادثة جماعية» is the room inside it.
  ///
  /// In ar, this message translates to:
  /// **'المحادثات'**
  String get navChat;

  /// The open room, as the segment that selects it. Named for what it IS — everyone together — rather than for the hall, so it pairs plainly with «مراسلة الإدارة» beside it: one conversation with everybody, one with the board.
  ///
  /// In ar, this message translates to:
  /// **'محادثة جماعية'**
  String get chatHall;

  /// The member's side of the private segment. He writes to الإدارة as an institution, never to a named officer, so whoever is on duty answers.
  ///
  /// In ar, this message translates to:
  /// **'مراسلة الإدارة'**
  String get chatToBoard;

  /// The same segment as chatToBoard, read from the board's side: the inbox of every member's private thread.
  ///
  /// In ar, this message translates to:
  /// **'الرسائل الخاصة'**
  String get chatInbox;

  /// Subtitle of the board row in the conversations list.
  ///
  /// In ar, this message translates to:
  /// **'اسأل عن اشتراكك أو أي أمرٍ يخصّ الجمعية'**
  String get chatBoardHint;

  /// The member side of the second segment: one list holding الإدارة and every other member, to message or to call. NOT «المحادثات» — that is navChat, the name of the whole SCREEN, and a room may not carry the container name. It pairs with «محادثة جماعية».
  ///
  /// In ar, this message translates to:
  /// **'محادثة خاصة'**
  String get chatConversations;

  /// The third segment: a member private conversation with another member. Members only — the admin cannot read one.
  ///
  /// In ar, this message translates to:
  /// **'العدايل'**
  String get chatDirect;

  /// Empty state of the member-to-member inbox.
  ///
  /// In ar, this message translates to:
  /// **'لا محادثات بعد — اختر عديلاً وابدأ'**
  String get chatDirectEmpty;

  /// Opens the list of members he may write to.
  ///
  /// In ar, this message translates to:
  /// **'مراسلة عديل'**
  String get chatDirectNew;

  /// Stated on the screen because the promise is invisible otherwise, and a man must know what is and is not read.
  ///
  /// In ar, this message translates to:
  /// **'هذه المحادثة بينكما وحدكما — لا تظهر للإدارة'**
  String get chatDirectPrivate;

  /// No description provided for @chatPrivateEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا رسائل خاصة بعد — اكتب للإدارة وسيصلك الرد هنا'**
  String get chatPrivateEmpty;

  /// No description provided for @chatInboxEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا رسائل خاصة من المشتركين'**
  String get chatInboxEmpty;

  /// No description provided for @chatHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رسالتك…'**
  String get chatHint;

  /// No description provided for @chatSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get chatSend;

  /// The button that opens the in-app emoji panel. «رموز» rather than «إيموجي»: the association writes Arabic and the word is already in use for symbols.
  ///
  /// In ar, this message translates to:
  /// **'رموز'**
  String get chatEmoji;

  /// No description provided for @chatUnreadCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{رسالة جديدة} =2{رسالتان جديدتان} few{{count} رسائل جديدة} other{{count} رسالة جديدة}}'**
  String chatUnreadCount(int count);

  /// No description provided for @chatUnreadMany.
  ///
  /// In ar, this message translates to:
  /// **'٩٩+'**
  String get chatUnreadMany;

  /// No description provided for @chatNewMessages.
  ///
  /// In ar, this message translates to:
  /// **'رسائل جديدة'**
  String get chatNewMessages;

  /// No description provided for @emojiFaces.
  ///
  /// In ar, this message translates to:
  /// **'وجوه'**
  String get emojiFaces;

  /// No description provided for @emojiHands.
  ///
  /// In ar, this message translates to:
  /// **'إيماءات ودعاء'**
  String get emojiHands;

  /// No description provided for @emojiHearts.
  ///
  /// In ar, this message translates to:
  /// **'قلوب'**
  String get emojiHearts;

  /// No description provided for @emojiOccasions.
  ///
  /// In ar, this message translates to:
  /// **'مناسبات'**
  String get emojiOccasions;

  /// No description provided for @emojiBackspace.
  ///
  /// In ar, this message translates to:
  /// **'حذف حرف'**
  String get emojiBackspace;

  /// No description provided for @chatEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا رسائل بعد — كن أول من يتحدث'**
  String get chatEmpty;

  /// The inbox stamp for a conversation whose last message was yesterday. Today shows the clock instead, and anything older shows the date — the rule every messaging app on these handsets already uses.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get chatYesterday;

  /// The tombstone left where a message was. The row survives so a gap in a conversation is visible rather than silent; the words themselves are erased in the database.
  ///
  /// In ar, this message translates to:
  /// **'حُذفت الرسالة'**
  String get chatDeleted;

  /// Badge beside the name of anyone who spoke as staff. An announcement about a meeting reads differently from a member's opinion of it.
  ///
  /// In ar, this message translates to:
  /// **'الإدارة'**
  String get chatFromBoard;

  /// No description provided for @chatDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الرسالة؟'**
  String get chatDeleteTitle;

  /// No description provided for @chatDeleteThisMessage.
  ///
  /// In ar, this message translates to:
  /// **'حذف هذه الرسالة'**
  String get chatDeleteThisMessage;

  /// No description provided for @chatSelectMessages.
  ///
  /// In ar, this message translates to:
  /// **'تحديد رسائل للحذف'**
  String get chatSelectMessages;

  /// No description provided for @chatSelectedCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} محددة'**
  String chatSelectedCount(int count);

  /// No description provided for @chatSelectAll.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل'**
  String get chatSelectAll;

  /// No description provided for @chatCancelSelection.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التحديد'**
  String get chatCancelSelection;

  /// No description provided for @chatDeleteManyTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف {count} رسالة؟'**
  String chatDeleteManyTitle(int count);

  /// No description provided for @chatDeletedMany.
  ///
  /// In ar, this message translates to:
  /// **'حُذفت {count} رسالة'**
  String chatDeletedMany(int count);

  /// No description provided for @chatClearThread.
  ///
  /// In ar, this message translates to:
  /// **'مسح المحادثة'**
  String get chatClearThread;

  /// No description provided for @chatClearThreadTitle.
  ///
  /// In ar, this message translates to:
  /// **'مسح المحادثة مع {name}؟'**
  String chatClearThreadTitle(String name);

  /// No description provided for @chatClearThreadBody.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف كل الرسائل في هذه المحادثة نهائيًا، من عندك ومن عند المشترك، ولا يمكن التراجع عن ذلك.'**
  String get chatClearThreadBody;

  /// No description provided for @chatClearedThread.
  ///
  /// In ar, this message translates to:
  /// **'مُسحت المحادثة ({count} رسالة)'**
  String chatClearedThread(int count);

  /// No description provided for @chatClearAllThreads.
  ///
  /// In ar, this message translates to:
  /// **'مسح كل الرسائل الخاصة'**
  String get chatClearAllThreads;

  /// No description provided for @chatClearAllTitle.
  ///
  /// In ar, this message translates to:
  /// **'مسح كل الرسائل الخاصة؟'**
  String get chatClearAllTitle;

  /// No description provided for @chatClearAllBody.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف كل المحادثات بين الإدارة والمشتركين ({count} محادثة) نهائيًا، من عندك ومن عندهم، ولا يمكن التراجع عن ذلك. المحادثة الجماعية لا تتأثر.'**
  String chatClearAllBody(int count);

  /// No description provided for @chatClearedAll.
  ///
  /// In ar, this message translates to:
  /// **'مُسحت كل الرسائل الخاصة ({count} رسالة)'**
  String chatClearedAll(int count);

  /// No description provided for @chatClearConfirm.
  ///
  /// In ar, this message translates to:
  /// **'مسح'**
  String get chatClearConfirm;

  /// No description provided for @chatDeleteBody.
  ///
  /// In ar, this message translates to:
  /// **'ستختفي الكلمات نهائياً ويبقى مكانها ظاهراً في المحادثة.'**
  String get chatDeleteBody;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navReceivables.
  ///
  /// In ar, this message translates to:
  /// **'الاستحقاقات'**
  String get navReceivables;

  /// Was التحصيل والسداد. Renamed because the screen is becoming the home of BOTH directions of money — collections in, and disbursements out of the treasury.
  ///
  /// In ar, this message translates to:
  /// **'العمليات'**
  String get navPayments;

  /// No description provided for @navPaymentsShort.
  ///
  /// In ar, this message translates to:
  /// **'العمليات'**
  String get navPaymentsShort;

  /// No description provided for @opsCollections.
  ///
  /// In ar, this message translates to:
  /// **'التحصيل'**
  String get opsCollections;

  /// No description provided for @opsDisbursements.
  ///
  /// In ar, this message translates to:
  /// **'الصرف'**
  String get opsDisbursements;

  /// No description provided for @opsDisbursementsSoon.
  ///
  /// In ar, this message translates to:
  /// **'نظام الصرف قيد الإنشاء — لم تُحدَّد بعد بيانات إيصال الصرف'**
  String get opsDisbursementsSoon;

  /// No description provided for @navCash.
  ///
  /// In ar, this message translates to:
  /// **'الصندوق'**
  String get navCash;

  /// No description provided for @navStatements.
  ///
  /// In ar, this message translates to:
  /// **'كشوف الحساب'**
  String get navStatements;

  /// No description provided for @navReports.
  ///
  /// In ar, this message translates to:
  /// **'التقارير'**
  String get navReports;

  /// No description provided for @navOfficials.
  ///
  /// In ar, this message translates to:
  /// **'المسؤولون'**
  String get navOfficials;

  /// No description provided for @navAudit.
  ///
  /// In ar, this message translates to:
  /// **'سجل العمليات'**
  String get navAudit;

  /// No description provided for @navSettings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get navSettings;

  /// No description provided for @navUsers.
  ///
  /// In ar, this message translates to:
  /// **'إدارة المستخدمين'**
  String get navUsers;

  /// No description provided for @navMore.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get navMore;

  /// No description provided for @roleAdmin.
  ///
  /// In ar, this message translates to:
  /// **'مدير النظام'**
  String get roleAdmin;

  /// No description provided for @roleFinanceManager.
  ///
  /// In ar, this message translates to:
  /// **'المدير المالي'**
  String get roleFinanceManager;

  /// No description provided for @roleTreasurer.
  ///
  /// In ar, this message translates to:
  /// **'أمين الصندوق'**
  String get roleTreasurer;

  /// No description provided for @roleViewer.
  ///
  /// In ar, this message translates to:
  /// **'مطّلع'**
  String get roleViewer;

  /// No description provided for @comingSoon.
  ///
  /// In ar, this message translates to:
  /// **'قيد الإنشاء'**
  String get comingSoon;

  /// No description provided for @comingSoonBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم بناء هذه الشاشة في مرحلة لاحقة.'**
  String get comingSoonBody;

  /// Runs on ONE phone and answers the question that otherwise needs two: will a call connect to somebody on a different network. It gathers ICE candidates and reports which kinds came back.
  ///
  /// In ar, this message translates to:
  /// **'فحص مسار الاتصال'**
  String get iceCheck;

  /// No description provided for @iceRunning.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الفحص… قد يستغرق ١٢ ثانية'**
  String get iceRunning;

  /// No description provided for @iceHost.
  ///
  /// In ar, this message translates to:
  /// **'الشبكة المحلية'**
  String get iceHost;

  /// No description provided for @iceStun.
  ///
  /// In ar, this message translates to:
  /// **'عنوانك العام (STUN)'**
  String get iceStun;

  /// No description provided for @iceRelay.
  ///
  /// In ar, this message translates to:
  /// **'خادم التحويل (TURN)'**
  String get iceRelay;

  /// No description provided for @iceGood.
  ///
  /// In ar, this message translates to:
  /// **'المكالمات تعمل بين شبكتين مختلفتين'**
  String get iceGood;

  /// No relay candidate came back. Two phones on different mobile networks will not connect. The fix is association_settings.ice_servers — a paid TURN — not a change to the app.
  ///
  /// In ar, this message translates to:
  /// **'المكالمات ستعمل على نفس الشبكة فقط'**
  String get iceWifiOnly;

  /// No description provided for @iceNone.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالشبكة'**
  String get iceNone;

  /// No description provided for @iceRelayNote.
  ///
  /// In ar, this message translates to:
  /// **'إن لم يظهر خادم التحويل، الإصلاح في إعدادات قاعدة البيانات لا في التطبيق'**
  String get iceRelayNote;

  /// No description provided for @callTitle.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة صوتية'**
  String get callTitle;

  /// No description provided for @callStart.
  ///
  /// In ar, this message translates to:
  /// **'اتصال صوتي'**
  String get callStart;

  /// No description provided for @callIncoming.
  ///
  /// In ar, this message translates to:
  /// **'{name} يتصل'**
  String callIncoming(String name);

  /// Title of the permanent notification Android REQUIRES while the foreground service runs. It cannot be hidden, so it is written to be useful: it says the association is listening.
  ///
  /// In ar, this message translates to:
  /// **'جمعية العدايل'**
  String get notifyServiceTitle;

  /// No description provided for @notifyServiceBody.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق يستقبل المكالمات والرسائل'**
  String get notifyServiceBody;

  /// No description provided for @notifyServiceChannel.
  ///
  /// In ar, this message translates to:
  /// **'عمل التطبيق في الخلفية'**
  String get notifyServiceChannel;

  /// No description provided for @notifyCallChannel.
  ///
  /// In ar, this message translates to:
  /// **'المكالمات'**
  String get notifyCallChannel;

  /// No description provided for @notifyCallChannelDesc.
  ///
  /// In ar, this message translates to:
  /// **'رنين المكالمات الواردة'**
  String get notifyCallChannelDesc;

  /// No description provided for @notifyChatChannel.
  ///
  /// In ar, this message translates to:
  /// **'الرسائل'**
  String get notifyChatChannel;

  /// No description provided for @notifyChatChannelDesc.
  ///
  /// In ar, this message translates to:
  /// **'رسائل مجلس العدايل والمحادثات الخاصة'**
  String get notifyChatChannelDesc;

  /// No description provided for @callDirectoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'اتصال بمشترك'**
  String get callDirectoryTitle;

  /// An empty directory almost always means the other members have not redeemed their access keys yet — something the admin can act on. Saying so beats a bare «لا يوجد».
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد مشترك فعّل تطبيقه بعد'**
  String get callDirectoryEmpty;

  /// No description provided for @callIncomingBody.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة واردة — اضغط للردّ'**
  String get callIncomingBody;

  /// No description provided for @chatNewMessagesBody.
  ///
  /// In ar, this message translates to:
  /// **'لديك رسائل جديدة في مجلس العدايل'**
  String get chatNewMessagesBody;

  /// No description provided for @callOngoing.
  ///
  /// In ar, this message translates to:
  /// **'مكالمة جارية — {name}'**
  String callOngoing(String name);

  /// No description provided for @callAnswer.
  ///
  /// In ar, this message translates to:
  /// **'ردّ'**
  String get callAnswer;

  /// No description provided for @callDecline.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get callDecline;

  /// No description provided for @callHangUp.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء'**
  String get callHangUp;

  /// No description provided for @callConnecting.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الاتصال…'**
  String get callConnecting;

  /// No description provided for @callRinging.
  ///
  /// In ar, this message translates to:
  /// **'يرنّ…'**
  String get callRinging;

  /// No description provided for @callTalking.
  ///
  /// In ar, this message translates to:
  /// **'متصل'**
  String get callTalking;

  /// No description provided for @callEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهت المكالمة'**
  String get callEnded;

  /// Shown when the media path never came up. Almost always TURN: the two handsets are behind carrier NAT and no relay answered. The fix is association_settings.ice_servers, not the app — see PATCH_20260821d.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الاتصال'**
  String get callFailed;

  /// No description provided for @callMute.
  ///
  /// In ar, this message translates to:
  /// **'كتم'**
  String get callMute;

  /// No description provided for @callUnmute.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الكتم'**
  String get callUnmute;

  /// No description provided for @callSpeaker.
  ///
  /// In ar, this message translates to:
  /// **'مكبر الصوت'**
  String get callSpeaker;

  /// No description provided for @callMicDenied.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن الاتصال بدون إذن الميكروفون'**
  String get callMicDenied;

  /// No description provided for @noSearchResults.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد نتائج لبحثك'**
  String get noSearchResults;

  /// The dues search box. It names the four things it matches, because a bare «بحث» leaves the user guessing whether a code or a month will work — and this box exists precisely because they do.
  ///
  /// In ar, this message translates to:
  /// **'ابحث باسم أو كود أو شهر أو حالة'**
  String get receivableSearchHint;

  /// Shown only while a search narrows the list. ⚠ The three totals above it do NOT change — they are the server's figures for the whole period — so without this line a filtered list under an unfiltered total reads as a fault.
  ///
  /// In ar, this message translates to:
  /// **'يعرض {shown} من {total}'**
  String receivableSearchCount(int shown, int total);

  /// No description provided for @debtBadge.
  ///
  /// In ar, this message translates to:
  /// **'مديونية {amount}'**
  String debtBadge(String amount);

  /// No description provided for @ageYears.
  ///
  /// In ar, this message translates to:
  /// **'{count} سنة'**
  String ageYears(int count);

  /// No description provided for @familySummary.
  ///
  /// In ar, this message translates to:
  /// **'ملخص المشترك'**
  String get familySummary;

  /// No description provided for @debt.
  ///
  /// In ar, this message translates to:
  /// **'المديونية'**
  String get debt;

  /// No description provided for @totalPaid.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المدفوع المعتمد'**
  String get totalPaid;

  /// No description provided for @personalData.
  ///
  /// In ar, this message translates to:
  /// **'البيانات الشخصية'**
  String get personalData;

  /// No description provided for @totalDue.
  ///
  /// In ar, this message translates to:
  /// **'المستحق'**
  String get totalDue;

  /// No description provided for @phone.
  ///
  /// In ar, this message translates to:
  /// **'الهاتف'**
  String get phone;

  /// No description provided for @dateOfBirth.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الميلاد'**
  String get dateOfBirth;

  /// No description provided for @registeredAt.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ التسجيل'**
  String get registeredAt;

  /// No description provided for @age.
  ///
  /// In ar, this message translates to:
  /// **'العمر'**
  String get age;

  /// No description provided for @notProvided.
  ///
  /// In ar, this message translates to:
  /// **'—'**
  String get notProvided;

  /// No description provided for @noReceivables.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم إنشاء استحقاقات بعد'**
  String get noReceivables;

  /// No description provided for @period.
  ///
  /// In ar, this message translates to:
  /// **'الشهر'**
  String get period;

  /// No description provided for @totalAmount.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get totalAmount;

  /// No description provided for @paidAmount.
  ///
  /// In ar, this message translates to:
  /// **'المسدد'**
  String get paidAmount;

  /// No description provided for @remainingAmount.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get remainingAmount;

  /// No description provided for @statusLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get statusLabel;

  /// No description provided for @issuedTotal.
  ///
  /// In ar, this message translates to:
  /// **'الاستحقاقات المنشأة'**
  String get issuedTotal;

  /// No description provided for @collectedTotal.
  ///
  /// In ar, this message translates to:
  /// **'المحصل'**
  String get collectedTotal;

  /// No description provided for @outstandingTotal.
  ///
  /// In ar, this message translates to:
  /// **'المديونية القائمة'**
  String get outstandingTotal;

  /// No description provided for @allPeriods.
  ///
  /// In ar, this message translates to:
  /// **'كل الأشهر'**
  String get allPeriods;

  /// No description provided for @statementsIntro.
  ///
  /// In ar, this message translates to:
  /// **'عرض تسلسلي للاستحقاقات والدفعات والرصيد.'**
  String get statementsIntro;

  /// No description provided for @selectFamily.
  ///
  /// In ar, this message translates to:
  /// **'اختر المشترك'**
  String get selectFamily;

  /// No description provided for @selectFamilyToView.
  ///
  /// In ar, this message translates to:
  /// **'اختر مشتركاً لعرض كشف الحساب'**
  String get selectFamilyToView;

  /// No description provided for @noMovements.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد حركات'**
  String get noMovements;

  /// No description provided for @movementDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get movementDate;

  /// No description provided for @movementRef.
  ///
  /// In ar, this message translates to:
  /// **'المرجع'**
  String get movementRef;

  /// No description provided for @movementType.
  ///
  /// In ar, this message translates to:
  /// **'الحركة'**
  String get movementType;

  /// No description provided for @movementDebit.
  ///
  /// In ar, this message translates to:
  /// **'استحقاق'**
  String get movementDebit;

  /// No description provided for @movementCredit.
  ///
  /// In ar, this message translates to:
  /// **'سداد'**
  String get movementCredit;

  /// No description provided for @movementBalance.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد'**
  String get movementBalance;

  /// No description provided for @movementNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات'**
  String get movementNote;

  /// No description provided for @closingBalance.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد الختامي'**
  String get closingBalance;

  /// No description provided for @notAssigned.
  ///
  /// In ar, this message translates to:
  /// **'غير محدد'**
  String get notAssigned;

  /// No description provided for @noPayments.
  ///
  /// In ar, this message translates to:
  /// **'لم تُسجَّل أي دفعة بعد'**
  String get noPayments;

  /// No description provided for @registerPayment.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل سداد'**
  String get registerPayment;

  /// No description provided for @receiptNo.
  ///
  /// In ar, this message translates to:
  /// **'رقم الإيصال'**
  String get receiptNo;

  /// No description provided for @amount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get amount;

  /// No description provided for @method.
  ///
  /// In ar, this message translates to:
  /// **'طريقة الدفع'**
  String get method;

  /// No description provided for @methodCash.
  ///
  /// In ar, this message translates to:
  /// **'نقداً'**
  String get methodCash;

  /// No description provided for @methodTransfer.
  ///
  /// In ar, this message translates to:
  /// **'تحويل مصرفي'**
  String get methodTransfer;

  /// No description provided for @reference.
  ///
  /// In ar, this message translates to:
  /// **'رقم مرجع التحويل'**
  String get reference;

  /// No description provided for @receiver.
  ///
  /// In ar, this message translates to:
  /// **'المستلم'**
  String get receiver;

  /// No description provided for @receiverNotConfigured.
  ///
  /// In ar, this message translates to:
  /// **'لم تُسجَّل أسماء المسؤولين بعد — أضفها من الإعدادات'**
  String get receiverNotConfigured;

  /// No description provided for @notesField.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات'**
  String get notesField;

  /// No description provided for @allocation.
  ///
  /// In ar, this message translates to:
  /// **'التوزيع'**
  String get allocation;

  /// No description provided for @currentDebt.
  ///
  /// In ar, this message translates to:
  /// **'المديونية الحالية'**
  String get currentDebt;

  /// No description provided for @payFullAmount.
  ///
  /// In ar, this message translates to:
  /// **'سداد كامل المديونية'**
  String get payFullAmount;

  /// No description provided for @allocationPreview.
  ///
  /// In ar, this message translates to:
  /// **'سيُوزَّع هذا المبلغ على:'**
  String get allocationPreview;

  /// No description provided for @confirmPayment.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد السداد'**
  String get confirmPayment;

  /// No description provided for @paymentSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل السداد وتوزيعه على أقدم الاستحقاقات'**
  String get paymentSaved;

  /// No description provided for @noDebtForFamily.
  ///
  /// In ar, this message translates to:
  /// **'هذا المشترك لا توجد عليه مديونية، لذلك لا يمكن تسجيل سداد.'**
  String get noDebtForFamily;

  /// No description provided for @amountTooHigh.
  ///
  /// In ar, this message translates to:
  /// **'الحد الأقصى {amount}'**
  String amountTooHigh(String amount);

  /// No description provided for @cancelAndReverse.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء وعكس'**
  String get cancelAndReverse;

  /// No description provided for @cancelReason.
  ///
  /// In ar, this message translates to:
  /// **'سبب الإلغاء'**
  String get cancelReason;

  /// No description provided for @cancelReasonHint.
  ///
  /// In ar, this message translates to:
  /// **'اذكر سبب إلغاء هذه الدفعة'**
  String get cancelReasonHint;

  /// No description provided for @cancelPaymentWarning.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إلغاء الدفعة وعكس أثرها على الاستحقاقات والصندوق مع بقاء السجل التاريخي.'**
  String get cancelPaymentWarning;

  /// No description provided for @confirmCancel.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الإلغاء'**
  String get confirmCancel;

  /// No description provided for @paymentCancelled.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء الدفعة وعكس أثرها'**
  String get paymentCancelled;

  /// No description provided for @registerDisbursement.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل صرف'**
  String get registerDisbursement;

  /// No description provided for @confirmDisbursement.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد الصرف'**
  String get confirmDisbursement;

  /// One of the two shapes a voucher takes. The عديل IS the heading, so this kind asks WHO and never which category.
  ///
  /// In ar, this message translates to:
  /// **'صرف لمشترك'**
  String get kindMember;

  /// The other shape: money spent on an occasion for everybody. Asks WHAT FOR, and records no payee at all — nobody receives فطور رمضان the way a member receives aid.
  ///
  /// In ar, this message translates to:
  /// **'صرف جماعي'**
  String get kindCollective;

  /// The label of the collective kind INSIDE the voucher form only (15/09, at the association's request: «يطلب تغيير المسمى الي صرف للأنساب … تغيير مسمي داخل الحاويه فقط»). The wire value stays جماعي and kindCollective keeps «صرف جماعي» on the treasury screen.
  ///
  /// In ar, this message translates to:
  /// **'صرف للأنساب'**
  String get kindCollectiveForm;

  /// No description provided for @expenseCategory.
  ///
  /// In ar, this message translates to:
  /// **'بند الصرف'**
  String get expenseCategory;

  /// No description provided for @categoryRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر بند الصرف'**
  String get categoryRequired;

  /// No description provided for @payee.
  ///
  /// In ar, this message translates to:
  /// **'المستفيد'**
  String get payee;

  /// No description provided for @payeeRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر المشترك المستفيد'**
  String get payeeRequired;

  /// Who RECEIVED a disbursement, in the aid ledger's detail block. ⚠ The voucher FORM calls the same person «المستفيد» (see `payee`) — two words for one role, kept only because the association asked for «المستلم» here by name. Unifying them is one value change in this file. Distinct from handedBy («المُسلِّم»), which is the officer who handed the money over; those two genuinely are different people and sit on adjacent lines.
  ///
  /// In ar, this message translates to:
  /// **'المستلم'**
  String get recipient;

  /// No description provided for @handedBy.
  ///
  /// In ar, this message translates to:
  /// **'المُسلِّم'**
  String get handedBy;

  /// No description provided for @disbursementDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الصرف'**
  String get disbursementDate;

  /// No description provided for @disbursementDateAuto.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ يُسجَّل تلقائياً بساعة الجمعية'**
  String get disbursementDateAuto;

  /// No description provided for @change.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get change;

  /// No description provided for @voucherNo.
  ///
  /// In ar, this message translates to:
  /// **'رقم الإيصال'**
  String get voucherNo;

  /// No description provided for @noDisbursements.
  ///
  /// In ar, this message translates to:
  /// **'لم يُسجَّل أي صرف بعد'**
  String get noDisbursements;

  /// No description provided for @totalDisbursed.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المصروف'**
  String get totalDisbursed;

  /// No description provided for @expenseByCategory.
  ///
  /// In ar, this message translates to:
  /// **'المصروف حسب البند'**
  String get expenseByCategory;

  /// Shown under the amount when a disbursement would overdraw the treasury. Mirrors rule 7's cap on the collection side, in the other direction: the association cannot pay out money it does not hold.
  ///
  /// In ar, this message translates to:
  /// **'رصيد الصندوق {amount} فقط'**
  String overTreasuryBalance(String amount);

  /// The balance is restated with the voucher number so an admin who has just emptied the fund learns it now rather than on the next attempt.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الصرف {voucher} — رصيد الصندوق الآن {balance}'**
  String disbursementSaved(String voucher, String balance);

  /// No description provided for @cancelDisbursement.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الصرف'**
  String get cancelDisbursement;

  /// No description provided for @cancelDisbursementWarning.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إلغاء إيصال الصرف وإعادة قيمته إلى رصيد الجمعية، مع بقاء السجل التاريخي.'**
  String get cancelDisbursementWarning;

  /// No description provided for @disbursementCancelled.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء الصرف وأُعيدت قيمته إلى الصندوق'**
  String get disbursementCancelled;

  /// Staff heading, third person: the association looking at one man's aid history.
  ///
  /// In ar, this message translates to:
  /// **'مصروفات للمشترك'**
  String get aidTitle;

  /// The same page in the member's own voice, inside his portal. The association's own wording.
  ///
  /// In ar, this message translates to:
  /// **'أسلافي'**
  String get myAidTitle;

  /// No description provided for @aidSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'بحث'**
  String get aidSearchHint;

  /// The COLLECTIVE spending, in a member's portal, beside «أسلافي». Renamed from «أسلاف للغير» to «أسلاف الأنساب» on 14/09 at the association's request. It lists vouchers with no payee only — read_collective_disbursements — so no member's name can appear on it.
  ///
  /// In ar, this message translates to:
  /// **'أسلاف الأنساب'**
  String get aidOthersTitle;

  /// No description provided for @aidOthersEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا صرف جماعي بعد'**
  String get aidOthersEmpty;

  /// No description provided for @aidOthersRecipients.
  ///
  /// In ar, this message translates to:
  /// **'حسب الوجه'**
  String get aidOthersRecipients;

  /// No description provided for @aidOthersAll.
  ///
  /// In ar, this message translates to:
  /// **'كل السندات'**
  String get aidOthersAll;

  /// The heading of the membership-value screen. «الجدوى» and not «الربح»: a mutual fund is not an investment, and the word chosen here is the one the whole screen depends on.
  ///
  /// In ar, this message translates to:
  /// **'الجدوى'**
  String get valueTitle;

  /// No description provided for @valuePaid.
  ///
  /// In ar, this message translates to:
  /// **'دفعتَ'**
  String get valuePaid;

  /// No description provided for @valueReceived.
  ///
  /// In ar, this message translates to:
  /// **'استلمتَ'**
  String get valueReceived;

  /// No description provided for @valueEven.
  ///
  /// In ar, this message translates to:
  /// **'دفعتَ واستلمتَ سواءً'**
  String get valueEven;

  /// No description provided for @valueShareTitle.
  ///
  /// In ar, this message translates to:
  /// **'ما عاد إليك من اشتراكك'**
  String get valueShareTitle;

  /// His own ratio, the association's formula: received ÷ paid × 100, to two decimals (returnPercentOf — integer hundredths, never a double). أيمن: 1,950 ÷ 8,015 × 100 = 24.33.
  ///
  /// In ar, this message translates to:
  /// **'عاد إليك {percent}% مما دفعت'**
  String valueShareOf(String percent);

  /// A man given more than he paid is the POINT of a تكافل fund, not an error, so it is stated plainly rather than capped and hidden.
  ///
  /// In ar, this message translates to:
  /// **'عاد إليك {percent}% مما دفعت — أكثر مما دفعت'**
  String valueShareOver(String percent);

  /// No description provided for @valueMonths.
  ///
  /// In ar, this message translates to:
  /// **'دفعتَ واستلمتَ سنةً بسنة'**
  String get valueMonths;

  /// No description provided for @valueYearsHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على السنة لترى تفاصيلها'**
  String get valueYearsHint;

  /// The row that folds everything before the app began: his subscriptions before 2025 are one opening receipt, while his aid is spread over a decade, so the years cannot be split honestly.
  ///
  /// In ar, this message translates to:
  /// **'حتى {year}'**
  String valueOpeningYear(String year);

  /// No description provided for @valueColMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر'**
  String get valueColMonth;

  /// No description provided for @valueColYear.
  ///
  /// In ar, this message translates to:
  /// **'السنة'**
  String get valueColYear;

  /// No description provided for @aidColDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get aidColDate;

  /// The ledger's leading column — first in the children list, which in RTL puts it at the FAR RIGHT. «#» rather than «تسلسل»: the symbol is read as 'number' in an Arabic table without translation, and the word was five letters wide over a column of one to three digits, so it was sizing the column for its own heading and taking that width from البند. It numbers the voucher in the man's FULL history, oldest as 1, so the number stays attached to the voucher while a search or a period narrows the list — the same rule the الإجمالي column follows. Numbering the visible rows instead would put a «1» beside a running total of 600.
  ///
  /// In ar, this message translates to:
  /// **'#'**
  String get aidColSerial;

  /// No description provided for @aidColCategory.
  ///
  /// In ar, this message translates to:
  /// **'البند'**
  String get aidColCategory;

  /// No description provided for @aidColAmount.
  ///
  /// In ar, this message translates to:
  /// **'القيمة'**
  String get aidColAmount;

  /// No description provided for @aidColRunning.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get aidColRunning;

  /// No description provided for @aidNoMatch.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد سند يطابق بحثك'**
  String get aidNoMatch;

  /// Shown above the ledger while a search filters it, so a reader knows the running-total column still belongs to the FULL history and not to what is on screen.
  ///
  /// In ar, this message translates to:
  /// **'{shown} من {total}'**
  String aidShowing(int shown, int total);

  /// No description provided for @disbursementNoteHint.
  ///
  /// In ar, this message translates to:
  /// **'اسم المولود، أو صاحب المناسبة'**
  String get disbursementNoteHint;

  /// No description provided for @disbursementNoteHelp.
  ///
  /// In ar, this message translates to:
  /// **'تظهر هذه الملاحظة في كشف المشترك بجانب البند، فيُعرف لماذا صُرف له.'**
  String get disbursementNoteHelp;

  /// No description provided for @aidNoteLabel.
  ///
  /// In ar, this message translates to:
  /// **'الملاحظات'**
  String get aidNoteLabel;

  /// Opens the aid ledger from a member's page. «سجل الأسلاف» is the association's own word for it, given by name. ⚠ Note for whoever reads this next: the record is of money the association GAVE and never deducts — a voucher writes no receivable, no payment and no allocation, and api_adeel_statement cannot reach it. The word «سلف» carries a sense of an advance to be repaid; nothing in the schema does. The label is the association's to choose, but it does not describe a debt and no code should ever start treating it as one.
  ///
  /// In ar, this message translates to:
  /// **'سجل الأسلاف'**
  String get openAid;

  /// No description provided for @aidTotal.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي ما صُرف له'**
  String get aidTotal;

  /// No description provided for @aidCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد السندات'**
  String get aidCount;

  /// No description provided for @aidByYear.
  ///
  /// In ar, this message translates to:
  /// **'حسب السنة'**
  String get aidByYear;

  /// No description provided for @aidVouchers.
  ///
  /// In ar, this message translates to:
  /// **'السندات'**
  String get aidVouchers;

  /// No description provided for @aidPanelTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get aidPanelTitle;

  /// No description provided for @aidVoucherCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} سند'**
  String aidVoucherCount(int count);

  /// No description provided for @noAid.
  ///
  /// In ar, this message translates to:
  /// **'لم يُصرف له شيء من الجمعية بعد'**
  String get noAid;

  /// No description provided for @noMyAid.
  ///
  /// In ar, this message translates to:
  /// **'لم يُصرف لك شيء من الجمعية بعد'**
  String get noMyAid;

  /// No description provided for @totalCollected.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المحصل'**
  String get totalCollected;

  /// No description provided for @collectedCash.
  ///
  /// In ar, this message translates to:
  /// **'المحصل نقداً'**
  String get collectedCash;

  /// No description provided for @collectedTransfer.
  ///
  /// In ar, this message translates to:
  /// **'المحصل بتحويل'**
  String get collectedTransfer;

  /// Treasury tile: every subscriber's unpaid balance, summed. Distinct from outstandingTotal (المديونية القائمة), which the admin receivables and reports screens use — the treasury asks a shorter question and the tile is narrow.
  ///
  /// In ar, this message translates to:
  /// **'المستحقات'**
  String get dueFromMembers;

  /// No description provided for @totalOutstanding.
  ///
  /// In ar, this message translates to:
  /// **'اشتراكات مستحقة'**
  String get totalOutstanding;

  /// Cash the association holds but has not earned: prepayments not yet settled against a billed month. It is subtracted from associationBalance, and register_disbursement refuses to spend past the same figure.
  ///
  /// In ar, this message translates to:
  /// **'عهد المشتركين'**
  String get heldForMembers;

  /// No description provided for @adeelCredit.
  ///
  /// In ar, this message translates to:
  /// **'العهدة'**
  String get adeelCredit;

  /// The treasury total, renamed. It is the LAST tile because it is the conclusion of the three above it — cash in, transfers in, still owed — rather than a fourth independent fact. `collectedThisYear` was removed with it: in an association's first year that tile showed the same number as this one.
  ///
  /// In ar, this message translates to:
  /// **'رصيد الجمعية'**
  String get associationBalance;

  /// How many vouchers made out to this subscriber are folded into his treasury card. Shown in red beside the receipt count, so a closed card says there is an outgoing side inside it. A COUNT and never an amount: two money figures side by side on one row invite the reader to subtract, and aid is never netted against what a member paid.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{سند صرف واحد} =2{سندا صرف} few{{count} سندات صرف} other{{count} سند صرف}}'**
  String voucherCount(int count);

  /// How many live receipts are folded into one subscriber's row on the treasury screen. It is what tells a reader the row opens at all.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا إيصالات} =1{إيصال واحد} =2{إيصالان} few{{count} إيصالات} other{{count} إيصالاً}}'**
  String receiptCount(int count);

  /// No description provided for @cashMovements.
  ///
  /// In ar, this message translates to:
  /// **'حركة الصندوق'**
  String get cashMovements;

  /// No description provided for @noCashMovements.
  ///
  /// In ar, this message translates to:
  /// **'لم تُسجَّل أي حركة صندوق بعد'**
  String get noCashMovements;

  /// The treasury screen's member container (15/09), renamed from «التحصيل» and folded: its heading carries the total of paid − received over every member, and it opens onto every member with his own net. Same reading as «الجدوى»; every figure comes from v_member_net.
  ///
  /// In ar, this message translates to:
  /// **'حركة العدايل'**
  String get membersMovementTitle;

  /// No description provided for @memberNetOwedToHim.
  ///
  /// In ar, this message translates to:
  /// **'صافي رصيد مستحق له'**
  String get memberNetOwedToHim;

  /// No description provided for @memberNetOwedByHim.
  ///
  /// In ar, this message translates to:
  /// **'رصيد مستحق عليه'**
  String get memberNetOwedByHim;

  /// No description provided for @memberNetEven.
  ///
  /// In ar, this message translates to:
  /// **'متعادل'**
  String get memberNetEven;

  /// No description provided for @membersNetOwedToThem.
  ///
  /// In ar, this message translates to:
  /// **'صافي رصيد مستحق لهم'**
  String get membersNetOwedToThem;

  /// No description provided for @membersNetOwedByThem.
  ///
  /// In ar, this message translates to:
  /// **'رصيد مستحق عليهم'**
  String get membersNetOwedByThem;

  /// No description provided for @todayLabel.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get todayLabel;

  /// No description provided for @thisMonthLabel.
  ///
  /// In ar, this message translates to:
  /// **'الشهر'**
  String get thisMonthLabel;

  /// No description provided for @movementTypeLabel.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get movementTypeLabel;

  /// No description provided for @voided.
  ///
  /// In ar, this message translates to:
  /// **'ملغي'**
  String get voided;

  /// No description provided for @generateReceivables.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء استحقاقات الشهر'**
  String get generateReceivables;

  /// No description provided for @generateConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء استحقاقات {period}'**
  String generateConfirmTitle(String period);

  /// No description provided for @generateConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إنشاء استحقاق لكل مشترك نشط لهذا الشهر. لا يمكن إنشاء استحقاق مكرر لنفس المشترك والشهر.'**
  String get generateConfirmBody;

  /// No description provided for @generateConfirm.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء'**
  String get generateConfirm;

  /// No description provided for @generateResult.
  ///
  /// In ar, this message translates to:
  /// **'تم إنشاء {created} استحقاق، وتم تجاوز {skipped}'**
  String generateResult(int created, int skipped);

  /// No description provided for @autoClose.
  ///
  /// In ar, this message translates to:
  /// **'إقفال الأشهر السابقة'**
  String get autoClose;

  /// No description provided for @autoCloseResult.
  ///
  /// In ar, this message translates to:
  /// **'تم إقفال {count} شهراً'**
  String autoCloseResult(int count);

  /// No description provided for @nothingToGenerate.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد استحقاقات جديدة لهذا الشهر'**
  String get nothingToGenerate;

  /// No description provided for @statAdeels.
  ///
  /// In ar, this message translates to:
  /// **'عدد المشتركين'**
  String get statAdeels;

  /// No description provided for @statTotalDebt.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المديونية'**
  String get statTotalDebt;

  /// No description provided for @statTotalCollected.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المحصل'**
  String get statTotalCollected;

  /// No description provided for @subActive.
  ///
  /// In ar, this message translates to:
  /// **'{count} نشط'**
  String subActive(int count);

  /// No description provided for @subIndebtedAdeels.
  ///
  /// In ar, this message translates to:
  /// **'{count} مشترك مدين'**
  String subIndebtedAdeels(int count);

  /// No description provided for @subCashTransfer.
  ///
  /// In ar, this message translates to:
  /// **'نقدي {cash} • تحويل {transfer}'**
  String subCashTransfer(String cash, String transfer);

  /// No description provided for @heldOfWhich.
  ///
  /// In ar, this message translates to:
  /// **'منها عهد للمشتركين {amount}'**
  String heldOfWhich(String amount);

  /// No description provided for @topDebtors.
  ///
  /// In ar, this message translates to:
  /// **'أعلى المديونيات'**
  String get topDebtors;

  /// No description provided for @noDebtsNow.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مديونيات حالية'**
  String get noDebtsNow;

  /// No description provided for @closeMonth.
  ///
  /// In ar, this message translates to:
  /// **'إقفال شهر'**
  String get closeMonth;

  /// No description provided for @selectPeriodTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر الشهر'**
  String get selectPeriodTitle;

  /// No description provided for @noPeriodsToClose.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أشهر قابلة للإقفال بعد.'**
  String get noPeriodsToClose;

  /// No description provided for @periodClosedBadge.
  ///
  /// In ar, this message translates to:
  /// **'مُقفل'**
  String get periodClosedBadge;

  /// No description provided for @periodClosedNote.
  ///
  /// In ar, this message translates to:
  /// **'أُقفل من قبل'**
  String get periodClosedNote;

  /// No description provided for @periodBlockedNote.
  ///
  /// In ar, this message translates to:
  /// **'أقفل ما قبله أولاً'**
  String get periodBlockedNote;

  /// The folded month-closing dialog (15/09): one container holding the newest closed month; tapping it opens every month underneath. The month that can be closed stays outside the fold.
  ///
  /// In ar, this message translates to:
  /// **'آخر شهر مُقفل'**
  String get periodLastClosed;

  /// No description provided for @periodShowAll.
  ///
  /// In ar, this message translates to:
  /// **'اضغط لعرض كل الأشهر'**
  String get periodShowAll;

  /// No description provided for @periodHideAll.
  ///
  /// In ar, this message translates to:
  /// **'اضغط لإخفاء القائمة'**
  String get periodHideAll;

  /// No description provided for @fromDate.
  ///
  /// In ar, this message translates to:
  /// **'من تاريخ'**
  String get fromDate;

  /// No description provided for @toDate.
  ///
  /// In ar, this message translates to:
  /// **'إلى تاريخ'**
  String get toDate;

  /// No description provided for @presetThisMonth.
  ///
  /// In ar, this message translates to:
  /// **'هذا الشهر'**
  String get presetThisMonth;

  /// No description provided for @presetLastMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر الماضي'**
  String get presetLastMonth;

  /// No description provided for @presetThisYear.
  ///
  /// In ar, this message translates to:
  /// **'هذه السنة'**
  String get presetThisYear;

  /// No description provided for @collectionDetail.
  ///
  /// In ar, this message translates to:
  /// **'تفصيل التحصيل'**
  String get collectionDetail;

  /// No description provided for @issuedCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} سجل'**
  String issuedCount(int count);

  /// No description provided for @collectedCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} دفعة'**
  String collectedCount(int count);

  /// No description provided for @partiallyPaidCount.
  ///
  /// In ar, this message translates to:
  /// **'السداد الجزئي'**
  String get partiallyPaidCount;

  /// No description provided for @openPartially.
  ///
  /// In ar, this message translates to:
  /// **'استحقاقات مفتوحة جزئياً'**
  String get openPartially;

  /// No description provided for @noReportRows.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد حركات في الفترة المحددة'**
  String get noReportRows;

  /// No description provided for @noAuditEntries.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد عمليات مسجلة'**
  String get noAuditEntries;

  /// No description provided for @auditActor.
  ///
  /// In ar, this message translates to:
  /// **'المستخدم'**
  String get auditActor;

  /// No description provided for @allEvents.
  ///
  /// In ar, this message translates to:
  /// **'كل العمليات'**
  String get allEvents;

  /// No description provided for @settingsWarning.
  ///
  /// In ar, this message translates to:
  /// **'قاعدة محاسبية: تعديل قيمة الاشتراك هنا لا يغيّر أي استحقاق سبق إنشاؤه.'**
  String get settingsWarning;

  /// No description provided for @generalSection.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات العامة'**
  String get generalSection;

  /// No description provided for @treasurerSection.
  ///
  /// In ar, this message translates to:
  /// **'أمين الصندوق'**
  String get treasurerSection;

  /// No description provided for @financeManagerSection.
  ///
  /// In ar, this message translates to:
  /// **'المدير المالي'**
  String get financeManagerSection;

  /// No description provided for @associationNameField.
  ///
  /// In ar, this message translates to:
  /// **'اسم الجمعية'**
  String get associationNameField;

  /// No description provided for @currencyField.
  ///
  /// In ar, this message translates to:
  /// **'العملة'**
  String get currencyField;

  /// No description provided for @memberFeeField.
  ///
  /// In ar, this message translates to:
  /// **'اشتراك العضو الشهري'**
  String get memberFeeField;

  /// Heads each month-exception row in Settings, directly under the monthly fee it is the exception TO. One word, because the row that follows it — a month and an amount — is the sentence.
  ///
  /// In ar, this message translates to:
  /// **'ماعدا'**
  String get feeExceptionLabel;

  /// No description provided for @backAction.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get backAction;

  /// No description provided for @feeExceptionAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة شهر مستثنى'**
  String get feeExceptionAdd;

  /// No description provided for @systemStartField.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ بداية العمل بالنظام'**
  String get systemStartField;

  /// No description provided for @fullNameField.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get fullNameField;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// Shown instead of sending a value Postgres cannot cast to numeric. Naming the field is the whole point: the server answers 22P02, which has no wording at all, so the admin was told 'something went wrong' about a box he may not have touched.
  ///
  /// In ar, this message translates to:
  /// **'«{field}» يجب أن يكون رقماً، أو اتركه فارغاً لإبقائه كما هو'**
  String invalidNumberField(String field);

  /// Same as invalidNumberField, for a date cast.
  ///
  /// In ar, this message translates to:
  /// **'«{field}» يجب أن يكون تاريخاً بالصيغة YYYY-MM-DD، أو اتركه فارغاً لإبقائه كما هو'**
  String invalidDateField(String field);

  /// No description provided for @settingsSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الإعدادات، ولن تتغير الاستحقاقات التاريخية'**
  String get settingsSaved;

  /// No description provided for @confirmChangesTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد التغييرات'**
  String get confirmChangesTitle;

  /// No description provided for @noChanges.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تغييرات'**
  String get noChanges;

  /// No description provided for @familyCodeTitle.
  ///
  /// In ar, this message translates to:
  /// **'لديك رمز اشتراك؟'**
  String get familyCodeTitle;

  /// No description provided for @familyCodeBody.
  ///
  /// In ar, this message translates to:
  /// **'إن أعطاك مسؤول الجمعية رمز دخول خاصاً بك، امسحه بالكاميرا أو اكتبه هنا لترى بيانات اشتراكك مباشرة.'**
  String get familyCodeBody;

  /// No description provided for @familyCodeField.
  ///
  /// In ar, this message translates to:
  /// **'رمز الاشتراك'**
  String get familyCodeField;

  /// No description provided for @familyCodeHint.
  ///
  /// In ar, this message translates to:
  /// **'XXXX-XXXX-XXXX'**
  String get familyCodeHint;

  /// No description provided for @familyCodeAction.
  ///
  /// In ar, this message translates to:
  /// **'دخول برمز الاشتراك'**
  String get familyCodeAction;

  /// No description provided for @familyCodeScan.
  ///
  /// In ar, this message translates to:
  /// **'امسح الرمز بالكاميرا'**
  String get familyCodeScan;

  /// No description provided for @familyCodeScanFailed.
  ///
  /// In ar, this message translates to:
  /// **'لم أتمكّن من قراءة الرمز. قرّب الكاميرا من الرمز وثبّت اليد، أو اكتب المفتاح بالأسفل.'**
  String get familyCodeScanFailed;

  /// No description provided for @familyCodeScanHint.
  ///
  /// In ar, this message translates to:
  /// **'صوّب الكاميرا نحو الرمز الظاهر في هاتف المسؤول'**
  String get familyCodeScanHint;

  /// No description provided for @familyCodeScanForeign.
  ///
  /// In ar, this message translates to:
  /// **'هذا ليس رمز دخول للجمعية'**
  String get familyCodeScanForeign;

  /// No description provided for @familyCodeScanNoCamera.
  ///
  /// In ar, this message translates to:
  /// **'لم يُسمح للتطبيق باستخدام الكاميرا. اسمح له من إعدادات الهاتف، أو اكتب المفتاح بالأسفل.'**
  String get familyCodeScanNoCamera;

  /// No description provided for @myFamilyTitle.
  ///
  /// In ar, this message translates to:
  /// **'اشتراكي'**
  String get myFamilyTitle;

  /// No description provided for @myFamilyIntro.
  ///
  /// In ar, this message translates to:
  /// **'بيانات اشتراكك ومدفوعاتك. للاطلاع فقط.'**
  String get myFamilyIntro;

  /// No description provided for @myStatementSection.
  ///
  /// In ar, this message translates to:
  /// **'كشف الحساب'**
  String get myStatementSection;

  /// No description provided for @statementSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'بحث'**
  String get statementSearchHint;

  /// No description provided for @clearSearch.
  ///
  /// In ar, this message translates to:
  /// **'مسح البحث'**
  String get clearSearch;

  /// No description provided for @statementShowing.
  ///
  /// In ar, this message translates to:
  /// **'عرض {shown} من {total} حركة'**
  String statementShowing(int shown, int total);

  /// No description provided for @statementShowMore.
  ///
  /// In ar, this message translates to:
  /// **'عرض {count} أخرى'**
  String statementShowMore(int count);

  /// No description provided for @statementShowAll.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get statementShowAll;

  /// No description provided for @ledgerParticulars.
  ///
  /// In ar, this message translates to:
  /// **'البيان'**
  String get ledgerParticulars;

  /// No description provided for @ledgerDebit.
  ///
  /// In ar, this message translates to:
  /// **'مدين'**
  String get ledgerDebit;

  /// No description provided for @ledgerCredit.
  ///
  /// In ar, this message translates to:
  /// **'دائن'**
  String get ledgerCredit;

  /// No description provided for @ledgerDebitCredit.
  ///
  /// In ar, this message translates to:
  /// **'مدين / دائن'**
  String get ledgerDebitCredit;

  /// No description provided for @ledgerBalance.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد'**
  String get ledgerBalance;

  /// No description provided for @ledgerTotals.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get ledgerTotals;

  /// No description provided for @balanceDueLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد المستحق عليك'**
  String get balanceDueLabel;

  /// No description provided for @balanceSettledLabel.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد رصيد مستحق'**
  String get balanceSettledLabel;

  /// No description provided for @issueCodeTitle.
  ///
  /// In ar, this message translates to:
  /// **'رمز دخول المشترك'**
  String get issueCodeTitle;

  /// No description provided for @issueCodeBody.
  ///
  /// In ar, this message translates to:
  /// **'أعطِ هذا الرمز للمشترك ليدخل ويرى بياناته فقط. إصدار رمز جديد يلغي القديم.'**
  String get issueCodeBody;

  /// No description provided for @issueCodeAction.
  ///
  /// In ar, this message translates to:
  /// **'إصدار رمز دخول'**
  String get issueCodeAction;

  /// No description provided for @issueCodeRegenerate.
  ///
  /// In ar, this message translates to:
  /// **'إصدار رمز جديد'**
  String get issueCodeRegenerate;

  /// No description provided for @issueCodeCopied.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ الرمز'**
  String get issueCodeCopied;

  /// No description provided for @issueCodeScanHint.
  ///
  /// In ar, this message translates to:
  /// **'يستطيع المشترك مسح هذا الرمز من تطبيقه بدل كتابة المفتاح.'**
  String get issueCodeScanHint;

  /// No description provided for @pendingRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلبات معلقة'**
  String get pendingRequests;

  /// No description provided for @allUsers.
  ///
  /// In ar, this message translates to:
  /// **'المستخدمون'**
  String get allUsers;

  /// No description provided for @approve.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد'**
  String get approve;

  /// No description provided for @suspend.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get suspend;

  /// No description provided for @reactivate.
  ///
  /// In ar, this message translates to:
  /// **'إعادة التنشيط'**
  String get reactivate;

  /// No description provided for @changeRole.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الدور'**
  String get changeRole;

  /// No description provided for @lastLogin.
  ///
  /// In ar, this message translates to:
  /// **'آخر دخول'**
  String get lastLogin;

  /// No description provided for @never.
  ///
  /// In ar, this message translates to:
  /// **'لم يدخل بعد'**
  String get never;

  /// No description provided for @noUsers.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد مستخدمون'**
  String get noUsers;

  /// No description provided for @userUpdated.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث الحساب'**
  String get userUpdated;

  /// No description provided for @cannotModifySelfNote.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكنك تعديل حسابك الشخصي'**
  String get cannotModifySelfNote;

  /// No description provided for @requiredField.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get requiredField;

  /// No description provided for @membershipStatusField.
  ///
  /// In ar, this message translates to:
  /// **'حالة العضوية'**
  String get membershipStatusField;

  /// No description provided for @statusActive.
  ///
  /// In ar, this message translates to:
  /// **'نشط'**
  String get statusActive;

  /// No description provided for @statusSuspended.
  ///
  /// In ar, this message translates to:
  /// **'موقوف'**
  String get statusSuspended;

  /// No description provided for @statusDeceased.
  ///
  /// In ar, this message translates to:
  /// **'متوفى'**
  String get statusDeceased;

  /// No description provided for @discardChangesTitle.
  ///
  /// In ar, this message translates to:
  /// **'تجاهل التغييرات؟'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesBody.
  ///
  /// In ar, this message translates to:
  /// **'لديك تغييرات غير محفوظة، هل تريد الخروج بدون حفظ؟'**
  String get discardChangesBody;

  /// No description provided for @discard.
  ///
  /// In ar, this message translates to:
  /// **'تجاهل'**
  String get discard;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @navRegister.
  ///
  /// In ar, this message translates to:
  /// **'المشتركين'**
  String get navRegister;

  /// No description provided for @addAdeel.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مشترك'**
  String get addAdeel;

  /// No description provided for @editAdeel.
  ///
  /// In ar, this message translates to:
  /// **'تعديل مشترك'**
  String get editAdeel;

  /// No description provided for @noAdeels.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد مشتركون مسجلون بعد'**
  String get noAdeels;

  /// No description provided for @registerIntro.
  ///
  /// In ar, this message translates to:
  /// **'كل مشترك يُسجَّل باسمه ويُحاسَب باشتراكه.'**
  String get registerIntro;

  /// No description provided for @adeelSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ بيانات المشترك'**
  String get adeelSaved;

  /// No description provided for @adeelDeleted.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف المشترك'**
  String get adeelDeleted;

  /// No description provided for @deleteAdeelTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف المشترك؟'**
  String get deleteAdeelTitle;

  /// No description provided for @deleteAdeelBody.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن التراجع. المشترك الذي له سجل مالي لا يُحذف — غيّر حالته إلى موقوف بدلاً من ذلك.'**
  String get deleteAdeelBody;

  /// No description provided for @monthlyFeeLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراك الشهري'**
  String get monthlyFeeLabel;

  /// No description provided for @openPeriodsBadge.
  ///
  /// In ar, this message translates to:
  /// **'{count} فترة مفتوحة'**
  String openPeriodsBadge(int count);

  /// No description provided for @issuedLabel.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المستحق'**
  String get issuedLabel;

  /// No description provided for @myBalanceNow.
  ///
  /// In ar, this message translates to:
  /// **'المستحق عليك'**
  String get myBalanceNow;

  /// The portal's own word for what the association has charged him, with myPaidTotal and myRemainingTotal beside it. The staff screens keep issuedTotal — the accounting term, and the name of a whole admin screen. A member is not reading an accounts ledger; he is reading what he was asked to pay, what he paid, and what is left.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراكات'**
  String get myIssuedTotal;

  /// No description provided for @myPaidTotal.
  ///
  /// In ar, this message translates to:
  /// **'المسدد'**
  String get myPaidTotal;

  /// No description provided for @myRemainingTotal.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get myRemainingTotal;

  /// Heads the hero when netBalance is NEGATIVE — the association is holding prepaid money for him. The LABEL changes with the sign, not only the colour, so red-green is never the only thing carrying the meaning.
  ///
  /// In ar, this message translates to:
  /// **'عهدتك لدى الجمعية'**
  String get myWalletTitle;

  /// No description provided for @myWalletBody.
  ///
  /// In ar, this message translates to:
  /// **'مبلغ مدفوع مقدماً، يُخصم تلقائياً من اشتراك كل شهر جديد'**
  String get myWalletBody;

  /// Shown in the payment sheet the moment the typed amount passes what the member owes. Overpaying is allowed now; this is what stops a treasurer who typed 5000 for 500 finding out from the receipt.
  ///
  /// In ar, this message translates to:
  /// **'أكثر من المستحق بـ {amount} — تُضاف إلى رصيده وتُخصم من الأشهر القادمة'**
  String creditNotice(String amount);

  /// Shown to an عديل whose access code was redeemed on a different handset. my_adeel_id() already refuses him; this is the sentence that keeps an empty screen from reading as a broken app.
  ///
  /// In ar, this message translates to:
  /// **'يلزمك مفتاح جديد'**
  String get deviceLockedTitle;

  /// No description provided for @deviceLockedBody.
  ///
  /// In ar, this message translates to:
  /// **'لا يُفتح التطبيق بعد تسجيل الخروج، ولا على جهاز غير الجهاز المسجّل، إلا بمفتاح جديد تستلمه من إدارة الجمعية. اطلبه ثم اكتبه في الخانة أدناه.'**
  String get deviceLockedBody;

  /// No description provided for @portalDetailsHint.
  ///
  /// In ar, this message translates to:
  /// **''**
  String get portalDetailsHint;

  /// No description provided for @portalBankHint.
  ///
  /// In ar, this message translates to:
  /// **''**
  String get portalBankHint;

  /// No description provided for @portalOfficialsHint.
  ///
  /// In ar, this message translates to:
  /// **''**
  String get portalOfficialsHint;

  /// The one-line summary on the الصندوق menu card. It says «للاطلاع فقط» on the card itself, not only inside: a member should know before he opens it that there is nothing here for him to act on.
  ///
  /// In ar, this message translates to:
  /// **''**
  String get portalTreasuryHint;

  /// Heading of the collapsed panel at the foot of the عديل portal. It holds what is left after the name, code and status moved up into the balance card: phone, join date, monthly fee.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل اشتراكي'**
  String get myDetailsTitle;

  /// No description provided for @ofTotal.
  ///
  /// In ar, this message translates to:
  /// **'من {amount}'**
  String ofTotal(String amount);

  /// No description provided for @settledUpTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا مستحقات عليك'**
  String get settledUpTitle;

  /// No description provided for @settledUpBody.
  ///
  /// In ar, this message translates to:
  /// **'كل اشتراكاتك مسدَّدة. شكراً لالتزامك.'**
  String get settledUpBody;

  /// No description provided for @openMonthsCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{شهر واحد غير مسدَّد} =2{شهران غير مسدَّدين} few{{count} أشهر غير مسدَّدة} other{{count} شهراً غير مسدَّد}}'**
  String openMonthsCount(int count);

  /// No description provided for @myDuesTitle.
  ///
  /// In ar, this message translates to:
  /// **'اشتراكاتي'**
  String get myDuesTitle;

  /// How many months are still outstanding, carried on the CLOSED row of the folded «الاشتراكات» section. A fold that hides the answer costs a tap to learn what a glance used to tell, so the heading keeps the one figure the section is opened for. «لا مستحقات» at zero is an ANSWER, not a count of nothing.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا مستحقات} =1{شهر واحد} =2{شهران} few{{count} أشهر} other{{count} شهراً}}'**
  String openPeriodsCount(int count);

  /// No description provided for @duesSection.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراكات'**
  String get duesSection;

  /// No description provided for @unbindTitle.
  ///
  /// In ar, this message translates to:
  /// **'فكّ ارتباط الحساب'**
  String get unbindTitle;

  /// No description provided for @unbindBody.
  ///
  /// In ar, this message translates to:
  /// **'سيُفصل بريدُ هذا المشترك وهاتفُه، ويُحذف مفتاحه. بعدها يستطيع أيُّ بريدٍ آخر أن يرتبط به عند إصدار مفتاح جديد. لا تفعل هذا إلا إذا تغيّر بريدُه أو أُخطئ في الربط.'**
  String get unbindBody;

  /// No description provided for @unbindConfirm.
  ///
  /// In ar, this message translates to:
  /// **'فكّ الارتباط'**
  String get unbindConfirm;

  /// No description provided for @unbindDone.
  ///
  /// In ar, this message translates to:
  /// **'تمّ فكّ الارتباط. أصدر مفتاحاً جديداً ليدخل.'**
  String get unbindDone;

  /// No description provided for @unbindNothing.
  ///
  /// In ar, this message translates to:
  /// **'لا حساب مرتبط بهذا المشترك.'**
  String get unbindNothing;

  /// No description provided for @arrearsBoardTitle.
  ///
  /// In ar, this message translates to:
  /// **'عليهم متأخرات'**
  String get arrearsBoardTitle;

  /// No description provided for @arrearsBoardClear.
  ///
  /// In ar, this message translates to:
  /// **'لا أحد عليه متأخرات، ولا عهدة لأحد.'**
  String get arrearsBoardClear;

  /// ⚠ SHORTENED BY REQUEST. It read «هذه التزامات الصندوق ومستحقاته على المشتركين. الأحمر: عليه. الأخضر: له عهدة مدفوعة مقدماً» — the first sentence described the panel a second time. What survives is the only part a reader cannot work out for himself: which colour means what.
  ///
  /// In ar, this message translates to:
  /// **'الأحمر: مستحقات عليه · الأخضر: له عهدة مدفوعة مقدماً'**
  String get arrearsBoardNote;

  /// No description provided for @arrearsMine.
  ///
  /// In ar, this message translates to:
  /// **'أنا'**
  String get arrearsMine;

  /// No description provided for @arrearsHeldLabel.
  ///
  /// In ar, this message translates to:
  /// **'له عهدة'**
  String get arrearsHeldLabel;

  /// No description provided for @arrearsAlsoHeld.
  ///
  /// In ar, this message translates to:
  /// **'وله عهدة {amount}'**
  String arrearsAlsoHeld(String amount);

  /// The Libyan dinar, as the association writes it. Named ONCE on the fund page — on the balance and on nothing else — so six figures in a column do not each repeat it.
  ///
  /// In ar, this message translates to:
  /// **'د.ل'**
  String get currency;

  /// No description provided for @chatNotifyHallFrom.
  ///
  /// In ar, this message translates to:
  /// **'مجلس العدايل · {who}'**
  String chatNotifyHallFrom(String who);

  /// No description provided for @chatNotifyAndMore.
  ///
  /// In ar, this message translates to:
  /// **'{body}  (و{more} أخرى)'**
  String chatNotifyAndMore(String body, int more);

  /// Shown when he has RECEIVED more than he paid. ⚠ It replaces «أعطتك الجمعية أكثر مما دفعتَ». The old wording avoided any word implying a debt, and the reason still stands: a disbursement is never a charge against his subscription — it writes no receivable, no payment and no allocation, so it cannot reach his statement and cannot be collected. This is a ledger reading of the same two figures, not an obligation, and the schema is what guarantees that.
  ///
  /// In ar, this message translates to:
  /// **'رصيد مستحق عليه'**
  String get valueOwedByHim;

  /// Shown when he has PAID more than he received. ⚠ It replaces «فائض تكافلك», whose note warned that calling it anything else «would teach members to stop paying once they are ahead» — the surplus of the men nothing happened to is exactly what covers the man something happened to. The association asked for the ledger wording knowingly; the warning is kept here so the trade is not forgotten.
  ///
  /// In ar, this message translates to:
  /// **'رصيد مستحق لك'**
  String get valueOwedToHim;

  /// No description provided for @themeLabel.
  ///
  /// In ar, this message translates to:
  /// **'شكل التطبيق'**
  String get themeLabel;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'عادي'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get themeDark;

  /// No description provided for @voicePlay.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل'**
  String get voicePlay;

  /// No description provided for @voiceStop.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get voiceStop;

  /// No description provided for @voiceRecord.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل صوتي'**
  String get voiceRecord;

  /// No description provided for @voiceRecording.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التسجيل…'**
  String get voiceRecording;

  /// No description provided for @voiceCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get voiceCancel;

  /// No description provided for @voiceNoMic.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن التسجيل بدون إذن الميكروفون'**
  String get voiceNoMic;

  /// No description provided for @voiceTooShort.
  ///
  /// In ar, this message translates to:
  /// **'المقطع قصير جداً'**
  String get voiceTooShort;

  /// No description provided for @navNotifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get navNotifications;

  /// The notifications tab, for a member and for the admin. The notices themselves — their titles and sentences — are written by the database (PATCH_20260913c), not by the ARB, so an older APK reads the same words a newer one does.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get noticesTitle;

  /// No description provided for @noticesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات بعد'**
  String get noticesEmpty;

  /// No description provided for @noticesEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'هنا يصلك كل ما يخصّك: السداد، والاستحقاق الشهري، والصرف، ورسائل الإدارة.'**
  String get noticesEmptyBody;

  /// No description provided for @noticesUnreadCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{إشعار جديد} =2{إشعاران جديدان} few{{count} إشعارات جديدة} other{{count} إشعار جديد}}'**
  String noticesUnreadCount(int count);

  /// No description provided for @noticeNew.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get noticeNew;

  /// No description provided for @noticeToEveryone.
  ///
  /// In ar, this message translates to:
  /// **'للجميع'**
  String get noticeToEveryone;

  /// No description provided for @noticeFallbackBody.
  ///
  /// In ar, this message translates to:
  /// **'لديك إشعار جديد من جمعية العدايل'**
  String get noticeFallbackBody;

  /// No description provided for @noticeAndMore.
  ///
  /// In ar, this message translates to:
  /// **'{body}  (و{more} أخرى)'**
  String noticeAndMore(String body, int more);

  /// No description provided for @notifyNoticeChannel.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات الجمعية'**
  String get notifyNoticeChannel;

  /// No description provided for @notifyNoticeChannelDesc.
  ///
  /// In ar, this message translates to:
  /// **'السداد والاستحقاقات والصرف ورسائل الإدارة'**
  String get notifyNoticeChannelDesc;

  /// The full-screen reading view a notice opens into — from the tab, the in-app banner, or a tap on the phone notification. It closes itself after thirty idle seconds (15/09).
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الإشعار'**
  String get noticeDetailTitle;

  /// No description provided for @noticePeekDismiss.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء الإشعار'**
  String get noticePeekDismiss;

  /// No description provided for @noticesMoreWaiting.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{وإشعار آخر في التبويب} =2{وإشعاران آخران في التبويب} few{و{count} إشعارات أخرى في التبويب} many{و{count} إشعارًا آخر في التبويب} other{و{count} إشعار آخر في التبويب}}'**
  String noticesMoreWaiting(int count);

  /// No description provided for @bylawsTitle.
  ///
  /// In ar, this message translates to:
  /// **'قانون الجمعية'**
  String get bylawsTitle;

  /// No description provided for @bylawsCamera.
  ///
  /// In ar, this message translates to:
  /// **'تصوير بالكاميرا'**
  String get bylawsCamera;

  /// No description provided for @bylawsFromDevice.
  ///
  /// In ar, this message translates to:
  /// **'رفع من الجهاز'**
  String get bylawsFromDevice;

  /// No description provided for @bylawsUploading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ رفع الصفحة {current} من {total}'**
  String bylawsUploading(int current, int total);

  /// No description provided for @bylawsAdded.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لم تُضف أي صفحة} =1{أُضيفت صفحة واحدة} =2{أُضيفت صفحتان} few{أُضيفت {count} صفحات} many{أُضيفت {count} صفحة} other{أُضيفت {count} صفحة}}'**
  String bylawsAdded(int count);

  /// No description provided for @bylawsAddedSomeRefused.
  ///
  /// In ar, this message translates to:
  /// **'أُضيفت {added} وتُركت {refused}: ليست صورة أو أكبر من 3 ميغابايت'**
  String bylawsAddedSomeRefused(int added, int refused);

  /// No description provided for @bylawsPickFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح الكاميرا أو الصور'**
  String get bylawsPickFailed;

  /// No description provided for @bylawsPageNumber.
  ///
  /// In ar, this message translates to:
  /// **'صفحة {number}'**
  String bylawsPageNumber(int number);

  /// No description provided for @bylawsDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف الصفحة'**
  String get bylawsDelete;

  /// No description provided for @bylawsDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الصفحة {number}؟'**
  String bylawsDeleteTitle(int number);

  /// No description provided for @bylawsDeleteConfirm.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get bylawsDeleteConfirm;

  /// No description provided for @bylawsDeleted.
  ///
  /// In ar, this message translates to:
  /// **'حُذفت الصفحة'**
  String get bylawsDeleted;

  /// No description provided for @bylawsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لم تُرفع صفحات قانون الجمعية بعد'**
  String get bylawsEmpty;

  /// No description provided for @proposalsTitle.
  ///
  /// In ar, this message translates to:
  /// **'مقترحات المشتركين'**
  String get proposalsTitle;

  /// No description provided for @proposalAddTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مقترح'**
  String get proposalAddTitle;

  /// No description provided for @proposalTitleLabel.
  ///
  /// In ar, this message translates to:
  /// **'عنوان المقترح'**
  String get proposalTitleLabel;

  /// No description provided for @proposalBodyLabel.
  ///
  /// In ar, this message translates to:
  /// **'المقترح'**
  String get proposalBodyLabel;

  /// No description provided for @proposalSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال المقترح'**
  String get proposalSend;

  /// No description provided for @proposalTitleEmpty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عنوان المقترح'**
  String get proposalTitleEmpty;

  /// No description provided for @proposalBodyEmpty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب نصَّ المقترح'**
  String get proposalBodyEmpty;

  /// No description provided for @proposalSent.
  ///
  /// In ar, this message translates to:
  /// **'أُرسل المقترح إلى الإدارة'**
  String get proposalSent;

  /// No description provided for @myProposalsHeading.
  ///
  /// In ar, this message translates to:
  /// **'مقترحاتي'**
  String get myProposalsHeading;

  /// No description provided for @myProposalsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لم ترسل مقترحًا بعد'**
  String get myProposalsEmpty;

  /// No description provided for @proposalAccepted.
  ///
  /// In ar, this message translates to:
  /// **'مقبول'**
  String get proposalAccepted;

  /// No description provided for @proposalPending.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get proposalPending;

  /// No description provided for @proposalDetailTitle.
  ///
  /// In ar, this message translates to:
  /// **'المقترح'**
  String get proposalDetailTitle;

  /// No description provided for @proposalAccept.
  ///
  /// In ar, this message translates to:
  /// **'قبول'**
  String get proposalAccept;

  /// No description provided for @proposalReject.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get proposalReject;

  /// No description provided for @proposalRejectTitle.
  ///
  /// In ar, this message translates to:
  /// **'رفض المقترح؟'**
  String get proposalRejectTitle;

  /// No description provided for @proposalRejectBody.
  ///
  /// In ar, this message translates to:
  /// **'سيُحذف المقترح نهائيًا، ويختفي من عندك ومن عند المشترك.'**
  String get proposalRejectBody;

  /// No description provided for @proposalAcceptedDone.
  ///
  /// In ar, this message translates to:
  /// **'قُبل المقترح وحُفظ'**
  String get proposalAcceptedDone;

  /// No description provided for @proposalRejectedDone.
  ///
  /// In ar, this message translates to:
  /// **'رُفض المقترح وحُذف'**
  String get proposalRejectedDone;

  /// No description provided for @proposalsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مقترحات'**
  String get proposalsEmpty;

  /// No description provided for @proposalNewFrom.
  ///
  /// In ar, this message translates to:
  /// **'مقترح جديد من {name}'**
  String proposalNewFrom(String name);

  /// No description provided for @proposalsWaitingHeading.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار القرار ({count})'**
  String proposalsWaitingHeading(int count);

  /// No description provided for @proposalsAcceptedHeading.
  ///
  /// In ar, this message translates to:
  /// **'المقبولة ({count})'**
  String proposalsAcceptedHeading(int count);

  /// No description provided for @noticesClearAll.
  ///
  /// In ar, this message translates to:
  /// **'مسح كل الإشعارات'**
  String get noticesClearAll;

  /// No description provided for @noticesClearTitle.
  ///
  /// In ar, this message translates to:
  /// **'مسح كل الإشعارات؟'**
  String get noticesClearTitle;

  /// No description provided for @noticesClearBody.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف كل الإشعارات ({count}) نهائيًا من عندك ومن عند كل المشتركين، ولا يمكن التراجع عن ذلك.'**
  String noticesClearBody(int count);

  /// No description provided for @noticesClearConfirm.
  ///
  /// In ar, this message translates to:
  /// **'مسح'**
  String get noticesClearConfirm;

  /// No description provided for @noticesCleared.
  ///
  /// In ar, this message translates to:
  /// **'حُذفت كل الإشعارات ({count})'**
  String noticesCleared(int count);

  /// No description provided for @noticesLogHeading.
  ///
  /// In ar, this message translates to:
  /// **'كل ما أُرسل'**
  String get noticesLogHeading;

  /// Printed above the admin's log so the privacy rule is stated in words: an individual voucher is never announced to everyone, matching read_collective_disbursements.
  ///
  /// In ar, this message translates to:
  /// **'السداد والاستحقاق والصرف الفردي تصل لصاحبها وحده، والصرف الجماعي ورسائل الإدارة تصل للجميع.'**
  String get noticesAdminRule;

  /// No description provided for @broadcastHeading.
  ///
  /// In ar, this message translates to:
  /// **'رسالة إلى المشتركين'**
  String get broadcastHeading;

  /// No description provided for @broadcastTitleLabel.
  ///
  /// In ar, this message translates to:
  /// **'العنوان (اختياري)'**
  String get broadcastTitleLabel;

  /// No description provided for @broadcastTitleHint.
  ///
  /// In ar, this message translates to:
  /// **'رسالة من الإدارة'**
  String get broadcastTitleHint;

  /// No description provided for @broadcastBodyLabel.
  ///
  /// In ar, this message translates to:
  /// **'نص الرسالة'**
  String get broadcastBodyLabel;

  /// No description provided for @broadcastSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get broadcastSend;

  /// No description provided for @broadcastEmpty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب نصّ الرسالة أولاً'**
  String get broadcastEmpty;

  /// No description provided for @broadcastConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'إرسال إلى الجميع؟'**
  String get broadcastConfirmTitle;

  /// No description provided for @broadcastConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'ستصل هذه الرسالة إلى جميع المشتركين فوراً، ولا يمكن سحبها بعد الإرسال.'**
  String get broadcastConfirmBody;

  /// No description provided for @broadcastSent.
  ///
  /// In ar, this message translates to:
  /// **'أُرسلت الرسالة إلى جميع المشتركين'**
  String get broadcastSent;

  /// No description provided for @noticeToAll.
  ///
  /// In ar, this message translates to:
  /// **'كل المشتركين'**
  String get noticeToAll;

  /// No description provided for @noticeToPicked.
  ///
  /// In ar, this message translates to:
  /// **'مشتركون محدَّدون'**
  String get noticeToPicked;

  /// No description provided for @noticePickMembers.
  ///
  /// In ar, this message translates to:
  /// **'اختيار المشتركين'**
  String get noticePickMembers;

  /// No description provided for @noticePickedCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} مشترك محدَّد'**
  String noticePickedCount(int count);

  /// No description provided for @noticePickNone.
  ///
  /// In ar, this message translates to:
  /// **'حدِّد مشتركاً واحداً على الأقل'**
  String get noticePickNone;

  /// No description provided for @noticeSendTitle.
  ///
  /// In ar, this message translates to:
  /// **'إرسال إلى المحدَّدين؟'**
  String get noticeSendTitle;

  /// No description provided for @noticeSendBody.
  ///
  /// In ar, this message translates to:
  /// **'ستصل هذه الرسالة إلى {count} من المشتركين وحدهم، ولا يراها غيرهم، ولا يمكن سحبها بعد الإرسال.'**
  String noticeSendBody(int count);

  /// No description provided for @noticeSentTo.
  ///
  /// In ar, this message translates to:
  /// **'أُرسلت الرسالة إلى {count} من المشتركين'**
  String noticeSentTo(int count);

  /// No description provided for @noticePickerTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر المشتركين'**
  String get noticePickerTitle;

  /// No description provided for @noticePickerSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم أو الرقم'**
  String get noticePickerSearch;

  /// No description provided for @noticePickerAll.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل'**
  String get noticePickerAll;

  /// No description provided for @noticePickerNone.
  ///
  /// In ar, this message translates to:
  /// **'مسح التحديد'**
  String get noticePickerNone;

  /// No description provided for @noticePickerDone.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get noticePickerDone;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In ar, this message translates to:
  /// **'يلزم تحديث التطبيق'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In ar, this message translates to:
  /// **'هذه النسخة قديمة ولا يمكن متابعة العمل بها. ثبّت النسخة الجديدة ثم افتح التطبيق من جديد.'**
  String get updateRequiredBody;

  /// No description provided for @updateRequiredVersion.
  ///
  /// In ar, this message translates to:
  /// **'رقم نسختك: {version}'**
  String updateRequiredVersion(String version);
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return LAr();
    case 'en':
      return LEn();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
