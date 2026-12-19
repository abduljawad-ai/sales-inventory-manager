import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'ShopStock'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your shop.'**
  String get loginSubtitle;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMe;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @loginMissingFields.
  ///
  /// In en, this message translates to:
  /// **'Please type your username and password.'**
  String get loginMissingFields;

  /// No description provided for @loginWrongDetails.
  ///
  /// In en, this message translates to:
  /// **'That username or password is not right.'**
  String get loginWrongDetails;

  /// No description provided for @loginNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet. Please try again when connected.'**
  String get loginNoInternet;

  /// No description provided for @loginProblem.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in. Please try again.'**
  String get loginProblem;

  /// No description provided for @accountTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'This account is turned off. Ask the owner.'**
  String get accountTurnedOff;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get navStock;

  /// No description provided for @navSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get navSales;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @navSell.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get navSell;

  /// No description provided for @navMySales.
  ///
  /// In en, this message translates to:
  /// **'My sales'**
  String get navMySales;

  /// No description provided for @homeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Today\'s numbers will appear here.'**
  String get homeEmpty;

  /// No description provided for @stockEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your stock will appear here.'**
  String get stockEmpty;

  /// No description provided for @salesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Sales will appear here.'**
  String get salesEmpty;

  /// No description provided for @moreTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTitle;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get versionLabel;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'No internet. Showing saved items.'**
  String get offlineBanner;

  /// No description provided for @ownerLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get ownerLabel;

  /// No description provided for @employeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get employeeLabel;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get somethingWentWrong;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @lowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStock;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Setup needed'**
  String get setupTitle;

  /// No description provided for @setupMessage.
  ///
  /// In en, this message translates to:
  /// **'Start the app with SUPABASE_URL and SUPABASE_ANON_KEY. See the README.'**
  String get setupMessage;

  /// No description provided for @noInternetTryAgain.
  ///
  /// In en, this message translates to:
  /// **'No internet. Please try again when connected.'**
  String get noInternetTryAgain;

  /// No description provided for @errUnitMaxStock.
  ///
  /// In en, this message translates to:
  /// **'A single phone can only have 1 in stock.'**
  String get errUnitMaxStock;

  /// No description provided for @stockSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or model'**
  String get stockSearchHint;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get filterHidden;

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get addProduct;

  /// No description provided for @stockNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No products match your search.'**
  String get stockNoMatches;

  /// No description provided for @showAsGrid.
  ///
  /// In en, this message translates to:
  /// **'Show as grid'**
  String get showAsGrid;

  /// No description provided for @showAsList.
  ///
  /// In en, this message translates to:
  /// **'Show as list'**
  String get showAsList;

  /// No description provided for @newProductTitle.
  ///
  /// In en, this message translates to:
  /// **'New product'**
  String get newProductTitle;

  /// No description provided for @editProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get editProductTitle;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @photoHint.
  ///
  /// In en, this message translates to:
  /// **'Take a photo or choose one'**
  String get photoHint;

  /// No description provided for @choosePhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get choosePhotoTitle;

  /// No description provided for @photoFromCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoFromCamera;

  /// No description provided for @photoFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get photoFromGallery;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open that photo. Please try again.'**
  String get photoFailed;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get nameLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @sellingPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get sellingPriceLabel;

  /// No description provided for @buyingPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Buying price'**
  String get buyingPriceLabel;

  /// No description provided for @howManyLabel.
  ///
  /// In en, this message translates to:
  /// **'How many in stock'**
  String get howManyLabel;

  /// No description provided for @warnBelowLabel.
  ///
  /// In en, this message translates to:
  /// **'Warn below'**
  String get warnBelowLabel;

  /// No description provided for @moreDetails.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get moreDetails;

  /// No description provided for @brandLabel.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get brandLabel;

  /// No description provided for @compatibleModelsLabel.
  ///
  /// In en, this message translates to:
  /// **'Works with models'**
  String get compatibleModelsLabel;

  /// No description provided for @conditionLabel.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get conditionLabel;

  /// No description provided for @conditionNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get conditionNew;

  /// No description provided for @conditionUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get conditionUsed;

  /// No description provided for @conditionRefurbished.
  ///
  /// In en, this message translates to:
  /// **'Refurbished'**
  String get conditionRefurbished;

  /// No description provided for @shelfLabel.
  ///
  /// In en, this message translates to:
  /// **'Shelf location'**
  String get shelfLabel;

  /// No description provided for @notesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesLabel;

  /// No description provided for @oneUsedPhone.
  ///
  /// In en, this message translates to:
  /// **'This is one used phone'**
  String get oneUsedPhone;

  /// No description provided for @oneUsedPhoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Use this for one phone. Stock is fixed at 1 and you can add its IMEI.'**
  String get oneUsedPhoneHelp;

  /// No description provided for @imeiLabel.
  ///
  /// In en, this message translates to:
  /// **'IMEI number (optional)'**
  String get imeiLabel;

  /// No description provided for @saveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @saveAndAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Save & add another'**
  String get saveAndAddAnother;

  /// No description provided for @copyLastProduct.
  ///
  /// In en, this message translates to:
  /// **'Copy last product'**
  String get copyLastProduct;

  /// No description provided for @productSaved.
  ///
  /// In en, this message translates to:
  /// **'Product saved.'**
  String get productSaved;

  /// No description provided for @productSavedPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Product saved, but the photo could not be uploaded. Open the product and add the photo again.'**
  String get productSavedPhotoFailed;

  /// No description provided for @errNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a product name.'**
  String get errNameRequired;

  /// No description provided for @errCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Please choose a category.'**
  String get errCategoryRequired;

  /// No description provided for @errPriceRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the selling price.'**
  String get errPriceRequired;

  /// No description provided for @errPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter the selling price as a number.'**
  String get errPriceInvalid;

  /// No description provided for @errQtyRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter how many you have.'**
  String get errQtyRequired;

  /// No description provided for @errQtyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter how many you have as a whole number.'**
  String get errQtyInvalid;

  /// No description provided for @errQtyNegative.
  ///
  /// In en, this message translates to:
  /// **'How many in stock cannot be less than 0.'**
  String get errQtyNegative;

  /// No description provided for @errNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a number.'**
  String get errNumberInvalid;

  /// No description provided for @errNumberNegative.
  ///
  /// In en, this message translates to:
  /// **'This number cannot be less than 0.'**
  String get errNumberNegative;

  /// No description provided for @productNotFound.
  ///
  /// In en, this message translates to:
  /// **'Product not found.'**
  String get productNotFound;

  /// No description provided for @inStockCount.
  ///
  /// In en, this message translates to:
  /// **'In stock: {count}'**
  String inStockCount(int count);

  /// No description provided for @stockHistory.
  ///
  /// In en, this message translates to:
  /// **'Stock history'**
  String get stockHistory;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'No stock changes yet.'**
  String get noHistory;

  /// No description provided for @addStock.
  ///
  /// In en, this message translates to:
  /// **'Add stock'**
  String get addStock;

  /// No description provided for @fixStockCount.
  ///
  /// In en, this message translates to:
  /// **'Fix stock count'**
  String get fixStockCount;

  /// No description provided for @hideProduct.
  ///
  /// In en, this message translates to:
  /// **'Hide product'**
  String get hideProduct;

  /// No description provided for @showProduct.
  ///
  /// In en, this message translates to:
  /// **'Show product again'**
  String get showProduct;

  /// No description provided for @hiddenNotice.
  ///
  /// In en, this message translates to:
  /// **'This product is hidden. It does not show while selling.'**
  String get hiddenNotice;

  /// No description provided for @hideConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Hide this product?'**
  String get hideConfirmTitle;

  /// No description provided for @hideConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'It will not show while selling. You can show it again later.'**
  String get hideConfirmBody;

  /// No description provided for @editButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editButton;

  /// No description provided for @addStockHelp.
  ///
  /// In en, this message translates to:
  /// **'How many are you adding?'**
  String get addStockHelp;

  /// No description provided for @fixStockHelp.
  ///
  /// In en, this message translates to:
  /// **'How many do you have now?'**
  String get fixStockHelp;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @stockUpdated.
  ///
  /// In en, this message translates to:
  /// **'Stock updated.'**
  String get stockUpdated;

  /// No description provided for @countFixed.
  ///
  /// In en, this message translates to:
  /// **'Stock count fixed.'**
  String get countFixed;

  /// No description provided for @productHidden.
  ///
  /// In en, this message translates to:
  /// **'Product hidden.'**
  String get productHidden;

  /// No description provided for @productShown.
  ///
  /// In en, this message translates to:
  /// **'Product is showing again.'**
  String get productShown;

  /// No description provided for @moveInitial.
  ///
  /// In en, this message translates to:
  /// **'First stock'**
  String get moveInitial;

  /// No description provided for @moveRestock.
  ///
  /// In en, this message translates to:
  /// **'Add stock'**
  String get moveRestock;

  /// No description provided for @moveSale.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get moveSale;

  /// No description provided for @moveSaleVoid.
  ///
  /// In en, this message translates to:
  /// **'Sale cancelled'**
  String get moveSaleVoid;

  /// No description provided for @moveAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Stock fixed'**
  String get moveAdjustment;

  /// No description provided for @moveDamage.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get moveDamage;

  /// No description provided for @inStockToggle.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get inStockToggle;

  /// No description provided for @cartBar.
  ///
  /// In en, this message translates to:
  /// **'Cart ({count}) · {total} →'**
  String cartBar(int count, String total);

  /// No description provided for @cartTitle.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cartTitle;

  /// No description provided for @cartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please add something to the cart first.'**
  String get cartEmpty;

  /// No description provided for @confirmSale.
  ///
  /// In en, this message translates to:
  /// **'Confirm sale'**
  String get confirmSale;

  /// No description provided for @saleSaved.
  ///
  /// In en, this message translates to:
  /// **'Sale saved'**
  String get saleSaved;

  /// No description provided for @saleSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving sale…'**
  String get saleSaving;

  /// No description provided for @paymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get paymentMethodLabel;

  /// No description provided for @customerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer name (optional)'**
  String get customerNameLabel;

  /// No description provided for @customerPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer phone (optional)'**
  String get customerPhoneLabel;

  /// No description provided for @priceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get priceLabel;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeItem;

  /// No description provided for @less.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get less;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @notEnoughStock.
  ///
  /// In en, this message translates to:
  /// **'Not enough stock for {name} ({count} left).'**
  String notEnoughStock(String name, int count);

  /// No description provided for @notEnoughStockSimple.
  ///
  /// In en, this message translates to:
  /// **'Not enough stock for {name}.'**
  String notEnoughStockSimple(String name);

  /// No description provided for @productUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This product is no longer available.'**
  String get productUnavailable;

  /// No description provided for @paymentMethodsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load payment methods. Please try again.'**
  String get paymentMethodsFailed;

  /// No description provided for @saleDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get saleDetailTitle;

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemsCount(int count);

  /// No description provided for @customerLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerLabel;

  /// No description provided for @totalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get totalLabel;

  /// No description provided for @saleNotFound.
  ///
  /// In en, this message translates to:
  /// **'Sale not found.'**
  String get saleNotFound;

  /// No description provided for @homeSalesToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get homeSalesToday;

  /// No description provided for @homeSaleCount.
  ///
  /// In en, this message translates to:
  /// **'Number of sales'**
  String get homeSaleCount;

  /// No description provided for @homeProfit.
  ///
  /// In en, this message translates to:
  /// **'Today\'s profit'**
  String get homeProfit;

  /// No description provided for @homeLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock items'**
  String get homeLowStock;

  /// No description provided for @liveActivity.
  ///
  /// In en, this message translates to:
  /// **'Live activity'**
  String get liveActivity;

  /// No description provided for @noActivityYet.
  ///
  /// In en, this message translates to:
  /// **'Sales will show up here as they happen.'**
  String get noActivityYet;

  /// No description provided for @soldBelowPrice.
  ///
  /// In en, this message translates to:
  /// **'Sold below price'**
  String get soldBelowPrice;

  /// No description provided for @byPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'By payment method'**
  String get byPaymentTitle;

  /// No description provided for @byEmployeeTitle.
  ///
  /// In en, this message translates to:
  /// **'By employee'**
  String get byEmployeeTitle;

  /// No description provided for @salesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sale} other{{count} sales}}'**
  String salesCount(int count);

  /// No description provided for @connectionConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connectionConnected;

  /// No description provided for @connectionConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connectionConnecting;

  /// No description provided for @connectionOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet'**
  String get connectionOffline;

  /// No description provided for @shopTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop time (PKT)'**
  String get shopTimeLabel;

  /// No description provided for @shopFallback.
  ///
  /// In en, this message translates to:
  /// **'My shop'**
  String get shopFallback;

  /// No description provided for @viewStock.
  ///
  /// In en, this message translates to:
  /// **'View stock →'**
  String get viewStock;

  /// No description provided for @viewAllSales.
  ///
  /// In en, this message translates to:
  /// **'View all sales →'**
  String get viewAllSales;

  /// No description provided for @acrossPaymentTypes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Across 1 payment type} other{Across {count} payment types}}'**
  String acrossPaymentTypes(int count);

  /// No description provided for @lastSaleAt.
  ///
  /// In en, this message translates to:
  /// **'Last sale {time}'**
  String lastSaleAt(String time);

  /// No description provided for @noSalesYet.
  ///
  /// In en, this message translates to:
  /// **'No sales yet today'**
  String get noSalesYet;

  /// No description provided for @marginToday.
  ///
  /// In en, this message translates to:
  /// **'{percent}% margin today'**
  String marginToday(String percent);

  /// No description provided for @productsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 product} other{{count} products}}'**
  String productsCount(int count);

  /// No description provided for @lowShort.
  ///
  /// In en, this message translates to:
  /// **'low'**
  String get lowShort;

  /// No description provided for @outShort.
  ///
  /// In en, this message translates to:
  /// **'out'**
  String get outShort;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get viewList;

  /// No description provided for @viewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get viewGrid;

  /// No description provided for @inStockOnly.
  ///
  /// In en, this message translates to:
  /// **'In stock only'**
  String get inStockOnly;

  /// No description provided for @sellHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any product to add to cart'**
  String get sellHint;

  /// No description provided for @checkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkoutTitle;

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayLabel;

  /// No description provided for @totalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get totalPaid;

  /// No description provided for @itemsSold.
  ///
  /// In en, this message translates to:
  /// **'Items sold'**
  String get itemsSold;

  /// No description provided for @qtyCount.
  ///
  /// In en, this message translates to:
  /// **'Qty {count}'**
  String qtyCount(int count);

  /// No description provided for @paidAtCounter.
  ///
  /// In en, this message translates to:
  /// **'Paid at counter'**
  String get paidAtCounter;

  /// No description provided for @saleFixNotice.
  ///
  /// In en, this message translates to:
  /// **'Need to fix a mistake? Ask the owner to cancel this sale.'**
  String get saleFixNotice;

  /// No description provided for @toggleDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Switch to dark mode'**
  String get toggleDarkMode;

  /// No description provided for @toggleLightMode.
  ///
  /// In en, this message translates to:
  /// **'Switch to light mode'**
  String get toggleLightMode;

  /// No description provided for @ownerAdminLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner · Admin'**
  String get ownerAdminLabel;

  /// No description provided for @counterLabel.
  ///
  /// In en, this message translates to:
  /// **'Counter'**
  String get counterLabel;

  /// No description provided for @backLabel.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backLabel;

  /// No description provided for @todaySalesWithCount.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales ({count})'**
  String todaySalesWithCount(int count);

  /// No description provided for @lowItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String lowItemsCount(int count);

  /// No description provided for @stockSummary.
  ///
  /// In en, this message translates to:
  /// **'{total} products · {low} low stock · {out} out of stock'**
  String stockSummary(int total, int low, int out);

  /// No description provided for @allCount.
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String allCount(int count);

  /// No description provided for @lowCount.
  ///
  /// In en, this message translates to:
  /// **'Low ({count})'**
  String lowCount(int count);

  /// No description provided for @outCount.
  ///
  /// In en, this message translates to:
  /// **'Out ({count})'**
  String outCount(int count);

  /// No description provided for @hiddenCount.
  ///
  /// In en, this message translates to:
  /// **'Hidden ({count})'**
  String hiddenCount(int count);

  /// No description provided for @leftCount.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String leftCount(int count);

  /// No description provided for @singleUnit.
  ///
  /// In en, this message translates to:
  /// **'1 unit'**
  String get singleUnit;

  /// No description provided for @warnBelowShort.
  ///
  /// In en, this message translates to:
  /// **'Warn below {count}'**
  String warnBelowShort(int count);

  /// No description provided for @confirmSaleWithTotal.
  ///
  /// In en, this message translates to:
  /// **'Confirm sale · {total}'**
  String confirmSaleWithTotal(String total);

  /// No description provided for @listPricePrefix.
  ///
  /// In en, this message translates to:
  /// **'List {price}'**
  String listPricePrefix(String price);

  /// No description provided for @unitPricePrefix.
  ///
  /// In en, this message translates to:
  /// **'Unit {price}'**
  String unitPricePrefix(String price);

  /// No description provided for @todaySalesRecorded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Today · 1 sale recorded} other{Today · {count} sales recorded}}'**
  String todaySalesRecorded(int count);

  /// No description provided for @todayTotal.
  ///
  /// In en, this message translates to:
  /// **'Today\'s total'**
  String get todayTotal;

  /// No description provided for @itemsSoldUnits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unit} other{{count} units}}'**
  String itemsSoldUnits(int count);

  /// No description provided for @waitingForInternet.
  ///
  /// In en, this message translates to:
  /// **'Waiting for internet'**
  String get waitingForInternet;

  /// No description provided for @backToStock.
  ///
  /// In en, this message translates to:
  /// **'Back to Stock'**
  String get backToStock;

  /// No description provided for @productPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Product photo'**
  String get productPhotoTitle;

  /// No description provided for @pickImage.
  ///
  /// In en, this message translates to:
  /// **'Pick image'**
  String get pickImage;

  /// No description provided for @moreDetailsOptional.
  ///
  /// In en, this message translates to:
  /// **'More details (optional)'**
  String get moreDetailsOptional;

  /// No description provided for @photoHelp.
  ///
  /// In en, this message translates to:
  /// **'Take or pick a clear photo so staff can spot the product fast.'**
  String get photoHelp;

  /// No description provided for @sellForEmployeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get sellForEmployeeLabel;

  /// No description provided for @saleLabel.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get saleLabel;

  /// No description provided for @clearCart.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearCart;

  /// No description provided for @mySalesSummary.
  ///
  /// In en, this message translates to:
  /// **'Today · {count} sales recorded'**
  String mySalesSummary(int count);

  /// No description provided for @saleDetailBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get saleDetailBackTitle;

  /// No description provided for @moreAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Your account and app information'**
  String get moreAccountHelp;

  /// No description provided for @noSalesSelected.
  ///
  /// In en, this message translates to:
  /// **'Pick a sale to see the details'**
  String get noSalesSelected;

  /// No description provided for @statusOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get statusOk;

  /// No description provided for @saveStock.
  ///
  /// In en, this message translates to:
  /// **'Save stock'**
  String get saveStock;

  /// No description provided for @lowStockSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} low'**
  String lowStockSummary(Object count);

  /// No description provided for @outOfStockSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} out'**
  String outOfStockSummary(Object count);

  /// No description provided for @currentlyInStock.
  ///
  /// In en, this message translates to:
  /// **'{name} · Currently {count} in stock'**
  String currentlyInStock(String name, int count);

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @closeButton.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeButton;

  /// No description provided for @doneButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneButton;

  /// No description provided for @callButton.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callButton;

  /// No description provided for @navUdhaar.
  ///
  /// In en, this message translates to:
  /// **'Udhaar'**
  String get navUdhaar;

  /// No description provided for @udhaarOwed.
  ///
  /// In en, this message translates to:
  /// **'Udhaar owed'**
  String get udhaarOwed;

  /// No description provided for @udhaarTotalOwed.
  ///
  /// In en, this message translates to:
  /// **'Total owed'**
  String get udhaarTotalOwed;

  /// No description provided for @udhaarOwedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 customer owes} other{{count} customers owe}}'**
  String udhaarOwedSubtitle(int count);

  /// No description provided for @udhaarSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or phone'**
  String get udhaarSearchHint;

  /// No description provided for @udhaarEmpty.
  ///
  /// In en, this message translates to:
  /// **'No one owes money right now.'**
  String get udhaarEmpty;

  /// No description provided for @udhaarNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No customers match your search.'**
  String get udhaarNoMatches;

  /// No description provided for @udhaarCustomerPaid.
  ///
  /// In en, this message translates to:
  /// **'Customer paid'**
  String get udhaarCustomerPaid;

  /// No description provided for @udhaarAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'How much did they pay?'**
  String get udhaarAmountLabel;

  /// No description provided for @udhaarRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment · {amount}'**
  String udhaarRecordPayment(String amount);

  /// No description provided for @udhaarRecordPaymentPlain.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get udhaarRecordPaymentPlain;

  /// No description provided for @udhaarPaymentSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded.'**
  String get udhaarPaymentSaved;

  /// No description provided for @udhaarPaymentHistoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer paid'**
  String get udhaarPaymentHistoryLabel;

  /// No description provided for @udhaarCreditSaleLabel.
  ///
  /// In en, this message translates to:
  /// **'Udhaar sale'**
  String get udhaarCreditSaleLabel;

  /// No description provided for @udhaarNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No udhaar history yet.'**
  String get udhaarNoHistory;

  /// No description provided for @udhaarCallFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the phone app.'**
  String get udhaarCallFailed;

  /// No description provided for @udhaarNeedsCustomer.
  ///
  /// In en, this message translates to:
  /// **'Name and phone are needed for udhaar.'**
  String get udhaarNeedsCustomer;

  /// No description provided for @customerNameRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get customerNameRequiredLabel;

  /// No description provided for @customerPhoneRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer phone'**
  String get customerPhoneRequiredLabel;

  /// No description provided for @udhaarPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get udhaarPhoneLabel;

  /// No description provided for @udhaarOwesLabel.
  ///
  /// In en, this message translates to:
  /// **'Owes'**
  String get udhaarOwesLabel;

  /// No description provided for @udhaarPaidUp.
  ///
  /// In en, this message translates to:
  /// **'All paid up'**
  String get udhaarPaidUp;

  /// No description provided for @udhaarAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter how much they paid as a number.'**
  String get udhaarAmountInvalid;

  /// No description provided for @udhaarAmountTooBig.
  ///
  /// In en, this message translates to:
  /// **'The amount cannot be more than what the customer owes.'**
  String get udhaarAmountTooBig;

  /// No description provided for @udhaarAmountRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter how much the customer paid.'**
  String get udhaarAmountRequired;

  /// No description provided for @udhaarHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get udhaarHistoryTitle;

  /// No description provided for @udhaarPickCustomer.
  ///
  /// In en, this message translates to:
  /// **'Pick a customer to see their udhaar.'**
  String get udhaarPickCustomer;

  /// No description provided for @udhaarCustomerNotFound.
  ///
  /// In en, this message translates to:
  /// **'Customer not found.'**
  String get udhaarCustomerNotFound;

  /// No description provided for @viewUdhaar.
  ///
  /// In en, this message translates to:
  /// **'View udhaar →'**
  String get viewUdhaar;

  /// No description provided for @rangeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get rangeToday;

  /// No description provided for @range7Days.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get range7Days;

  /// No description provided for @range30Days.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get range30Days;

  /// No description provided for @rangeAll.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get rangeAll;

  /// No description provided for @salesAllStaff.
  ///
  /// In en, this message translates to:
  /// **'All staff'**
  String get salesAllStaff;

  /// No description provided for @salesAllPayments.
  ///
  /// In en, this message translates to:
  /// **'All payments'**
  String get salesAllPayments;

  /// No description provided for @salesNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No sales match these filters.'**
  String get salesNoMatches;

  /// No description provided for @salesFiltersDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get salesFiltersDate;

  /// No description provided for @salesFiltersStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get salesFiltersStaff;

  /// No description provided for @soldByLabel.
  ///
  /// In en, this message translates to:
  /// **'Sold by'**
  String get soldByLabel;

  /// No description provided for @profitLabel.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get profitLabel;

  /// No description provided for @saleProfitLabel.
  ///
  /// In en, this message translates to:
  /// **'Profit on this sale'**
  String get saleProfitLabel;

  /// No description provided for @costProfitLine.
  ///
  /// In en, this message translates to:
  /// **'Buying {cost} · Profit {profit}'**
  String costProfitLine(String cost, String profit);

  /// No description provided for @cancelSaleButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel sale'**
  String get cancelSaleButton;

  /// No description provided for @cancelSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this sale?'**
  String get cancelSaleTitle;

  /// No description provided for @cancelSaleBody.
  ///
  /// In en, this message translates to:
  /// **'Stock goes back into stock. This cannot be undone.'**
  String get cancelSaleBody;

  /// No description provided for @cancelSaleReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Why are you cancelling it?'**
  String get cancelSaleReasonLabel;

  /// No description provided for @cancelSaleKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep sale'**
  String get cancelSaleKeep;

  /// No description provided for @cancelSaleReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please say why this sale is cancelled.'**
  String get cancelSaleReasonRequired;

  /// No description provided for @saleCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sale cancelled.'**
  String get saleCancelled;

  /// No description provided for @cancelledBecause.
  ///
  /// In en, this message translates to:
  /// **'Cancelled because: {reason}'**
  String cancelledBecause(String reason);

  /// No description provided for @onUdhaarBadge.
  ///
  /// In en, this message translates to:
  /// **'On udhaar'**
  String get onUdhaarBadge;

  /// No description provided for @teamTitle.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get teamTitle;

  /// No description provided for @teamSubtitle.
  ///
  /// In en, this message translates to:
  /// **'People who can sign in and sell'**
  String get teamSubtitle;

  /// No description provided for @addEmployee.
  ///
  /// In en, this message translates to:
  /// **'Add employee'**
  String get addEmployee;

  /// No description provided for @addEmployeeTitle.
  ///
  /// In en, this message translates to:
  /// **'Add employee'**
  String get addEmployeeTitle;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullNameLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Type a new password for {name}.'**
  String resetPasswordBody(String name);

  /// No description provided for @resetPasswordButton.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPasswordButton;

  /// No description provided for @turnOffAccess.
  ///
  /// In en, this message translates to:
  /// **'Turn off access'**
  String get turnOffAccess;

  /// No description provided for @turnOnAccess.
  ///
  /// In en, this message translates to:
  /// **'Turn on access'**
  String get turnOnAccess;

  /// No description provided for @turnOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off this account?'**
  String get turnOffTitle;

  /// No description provided for @turnOffBody.
  ///
  /// In en, this message translates to:
  /// **'They will not be able to sign in or sell until you turn it back on.'**
  String get turnOffBody;

  /// No description provided for @turnOffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOffConfirm;

  /// No description provided for @employeeAdded.
  ///
  /// In en, this message translates to:
  /// **'Employee added.'**
  String get employeeAdded;

  /// No description provided for @employeeTurnedOn.
  ///
  /// In en, this message translates to:
  /// **'Access turned on.'**
  String get employeeTurnedOn;

  /// No description provided for @employeeTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'Access turned off.'**
  String get employeeTurnedOff;

  /// No description provided for @passwordResetDone.
  ///
  /// In en, this message translates to:
  /// **'Password changed.'**
  String get passwordResetDone;

  /// No description provided for @employeeNotFound.
  ///
  /// In en, this message translates to:
  /// **'Employee not found.'**
  String get employeeNotFound;

  /// No description provided for @noEmployeesYet.
  ///
  /// In en, this message translates to:
  /// **'No employees yet. Add one to let them sign in and sell.'**
  String get noEmployeesYet;

  /// No description provided for @employeeActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get employeeActiveBadge;

  /// No description provided for @employeeTurnedOffBadge.
  ///
  /// In en, this message translates to:
  /// **'Turned off'**
  String get employeeTurnedOffBadge;

  /// No description provided for @usernameHint.
  ///
  /// In en, this message translates to:
  /// **'Lowercase letters and numbers, e.g. ali'**
  String get usernameHint;

  /// No description provided for @errFullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the employee\'s name.'**
  String get errFullNameRequired;

  /// No description provided for @errUsernameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Username must be 2–30 characters: letters, numbers, dots, dashes or underscores.'**
  String get errUsernameInvalid;

  /// No description provided for @errPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a password.'**
  String get errPasswordRequired;

  /// No description provided for @errPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get errPasswordShort;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsShopSection.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get settingsShopSection;

  /// No description provided for @shopNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get shopNameLabel;

  /// No description provided for @defaultLowStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Default warn-below level'**
  String get defaultLowStockLabel;

  /// No description provided for @defaultLowStockHelp.
  ///
  /// In en, this message translates to:
  /// **'New products start with this warn level. You can change it on each product.'**
  String get defaultLowStockHelp;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Shop details saved.'**
  String get settingsSaved;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @categoryNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get categoryNameLabel;

  /// No description provided for @paymentMethodsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get paymentMethodsTitle;

  /// No description provided for @addPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Add payment method'**
  String get addPaymentMethod;

  /// No description provided for @paymentMethodNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment method name'**
  String get paymentMethodNameLabel;

  /// No description provided for @renameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameTitle;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name.'**
  String get nameRequired;

  /// No description provided for @nameAlreadyUsed.
  ///
  /// In en, this message translates to:
  /// **'That name is already used.'**
  String get nameAlreadyUsed;

  /// No description provided for @udhaarMethodFixed.
  ///
  /// In en, this message translates to:
  /// **'Used for udhaar sales. Keep it on.'**
  String get udhaarMethodFixed;

  /// No description provided for @itemSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get itemSaved;

  /// No description provided for @errShopNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the shop name.'**
  String get errShopNameRequired;

  /// No description provided for @errNumberIntegerRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a whole number.'**
  String get errNumberIntegerRequired;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTitle;

  /// No description provided for @exportStockCsv.
  ///
  /// In en, this message translates to:
  /// **'Stock CSV'**
  String get exportStockCsv;

  /// No description provided for @exportSalesCsv.
  ///
  /// In en, this message translates to:
  /// **'Sales CSV'**
  String get exportSalesCsv;

  /// No description provided for @exportUdhaarCsv.
  ///
  /// In en, this message translates to:
  /// **'Udhaar CSV'**
  String get exportUdhaarCsv;

  /// No description provided for @exportStockHelp.
  ///
  /// In en, this message translates to:
  /// **'All products with buying price, selling price and stock.'**
  String get exportStockHelp;

  /// No description provided for @exportSalesHelp.
  ///
  /// In en, this message translates to:
  /// **'Sales between the two dates.'**
  String get exportSalesHelp;

  /// No description provided for @exportUdhaarHelp.
  ///
  /// In en, this message translates to:
  /// **'Every customer who still owes money.'**
  String get exportUdhaarHelp;

  /// No description provided for @dateFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get dateFromLabel;

  /// No description provided for @dateToLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get dateToLabel;

  /// No description provided for @exportButton.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportButton;

  /// No description provided for @exporting.
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get exporting;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export. Please try again.'**
  String get exportFailed;

  /// No description provided for @exportEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to export yet.'**
  String get exportEmpty;

  /// No description provided for @exportReady.
  ///
  /// In en, this message translates to:
  /// **'Export ready.'**
  String get exportReady;

  /// No description provided for @exportDateInvalid.
  ///
  /// In en, this message translates to:
  /// **'The second date must be the same or after the first date.'**
  String get exportDateInvalid;

  /// No description provided for @appSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get appSectionTitle;

  /// No description provided for @checkForUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for update'**
  String get checkForUpdate;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// No description provided for @updateAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is ready. Please update when you can.'**
  String updateAvailableBody(String version);

  /// No description provided for @updateForceBody.
  ///
  /// In en, this message translates to:
  /// **'This version is too old. Please update to keep using the app.'**
  String get updateForceBody;

  /// No description provided for @updateDownloadButton.
  ///
  /// In en, this message translates to:
  /// **'Download update'**
  String get updateDownloadButton;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You are using the latest version.'**
  String get updateUpToDate;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates. Please try again.'**
  String get updateCheckFailed;

  /// No description provided for @updateOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the download link.'**
  String get updateOpenFailed;

  /// No description provided for @moreTeamHelp.
  ///
  /// In en, this message translates to:
  /// **'Add staff and manage who can sign in.'**
  String get moreTeamHelp;

  /// No description provided for @moreSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Shop name, categories, payment methods.'**
  String get moreSettingsHelp;

  /// No description provided for @moreExportHelp.
  ///
  /// In en, this message translates to:
  /// **'Download stock, sales and udhaar as CSV.'**
  String get moreExportHelp;

  /// No description provided for @appInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get appInfoTitle;

  /// No description provided for @saleWaitingInternet.
  ///
  /// In en, this message translates to:
  /// **'Sale saved. Waiting for internet.'**
  String get saleWaitingInternet;

  /// No description provided for @needsFixing.
  ///
  /// In en, this message translates to:
  /// **'Needs fixing'**
  String get needsFixing;

  /// No description provided for @tryNow.
  ///
  /// In en, this message translates to:
  /// **'Try now'**
  String get tryNow;

  /// No description provided for @removeQueuedTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this sale?'**
  String get removeQueuedTitle;

  /// No description provided for @removeQueuedBody.
  ///
  /// In en, this message translates to:
  /// **'It was not saved. You can ring it up again with the correct details.'**
  String get removeQueuedBody;

  /// No description provided for @removeQueuedConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeQueuedConfirm;

  /// No description provided for @queuedSaleRemoved.
  ///
  /// In en, this message translates to:
  /// **'Sale removed.'**
  String get queuedSaleRemoved;

  /// No description provided for @queuedSaleErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'This sale could not be saved'**
  String get queuedSaleErrorTitle;

  /// No description provided for @onlineAgain.
  ///
  /// In en, this message translates to:
  /// **'Online again.'**
  String get onlineAgain;

  /// No description provided for @checkingForUpdate.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checkingForUpdate;

  /// No description provided for @deleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButton;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this?'**
  String get deleteTitle;

  /// No description provided for @deleteBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get deleteBody;

  /// No description provided for @errInUse.
  ///
  /// In en, this message translates to:
  /// **'This is used by products or sales. Turn it off instead.'**
  String get errInUse;

  /// No description provided for @offLabel.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get offLabel;

  /// No description provided for @moreToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop tools'**
  String get moreToolsTitle;

  /// No description provided for @moreAppTitle.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get moreAppTitle;

  /// No description provided for @saleCostLabel.
  ///
  /// In en, this message translates to:
  /// **'Buying cost'**
  String get saleCostLabel;

  /// No description provided for @saleTotalProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get saleTotalProfit;

  /// No description provided for @saleItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get saleItemsTitle;

  /// No description provided for @udhaarPaymentNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get udhaarPaymentNoteHint;

  /// No description provided for @callCustomer.
  ///
  /// In en, this message translates to:
  /// **'Call customer'**
  String get callCustomer;

  /// No description provided for @udhaarOwesAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} owed'**
  String udhaarOwesAmount(Object amount);

  /// No description provided for @saleQueueRetryHint.
  ///
  /// In en, this message translates to:
  /// **'It will keep trying while the app is open.'**
  String get saleQueueRetryHint;

  /// No description provided for @savingLabel.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get savingLabel;

  /// No description provided for @udhaarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customers who still owe money'**
  String get udhaarSubtitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shop name, categories and payment methods'**
  String get settingsSubtitle;

  /// No description provided for @exportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Download your lists as CSV files'**
  String get exportSubtitle;

  /// No description provided for @itemTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get itemTurnOn;

  /// No description provided for @itemTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get itemTurnOff;

  /// No description provided for @settingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the shop details. Please try again.'**
  String get settingsLoadFailed;

  /// No description provided for @teamLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the team. Please try again.'**
  String get teamLoadFailed;

  /// No description provided for @categoriesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load categories. Please try again.'**
  String get categoriesLoadFailed;

  /// No description provided for @paymentMethodsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load payment methods. Please try again.'**
  String get paymentMethodsLoadFailed;

  /// No description provided for @csvProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get csvProduct;

  /// No description provided for @csvCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get csvCategory;

  /// No description provided for @csvBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get csvBrand;

  /// No description provided for @csvSellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get csvSellingPrice;

  /// No description provided for @csvBuyingPrice.
  ///
  /// In en, this message translates to:
  /// **'Buying price'**
  String get csvBuyingPrice;

  /// No description provided for @csvStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get csvStock;

  /// No description provided for @csvLowStockLevel.
  ///
  /// In en, this message translates to:
  /// **'Warn below'**
  String get csvLowStockLevel;

  /// No description provided for @csvCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get csvCondition;

  /// No description provided for @csvShelf.
  ///
  /// In en, this message translates to:
  /// **'Shelf'**
  String get csvShelf;

  /// No description provided for @csvNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get csvNotes;

  /// No description provided for @csvDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get csvDate;

  /// No description provided for @csvTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get csvTime;

  /// No description provided for @csvStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get csvStaff;

  /// No description provided for @csvCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get csvCustomer;

  /// No description provided for @csvPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get csvPhone;

  /// No description provided for @csvPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get csvPayment;

  /// No description provided for @csvQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get csvQuantity;

  /// No description provided for @csvPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get csvPrice;

  /// No description provided for @csvTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get csvTotal;

  /// No description provided for @csvStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get csvStatus;

  /// No description provided for @csvCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get csvCancelled;

  /// No description provided for @csvOwed.
  ///
  /// In en, this message translates to:
  /// **'Owed'**
  String get csvOwed;

  /// No description provided for @updateCheckingOnLaunch.
  ///
  /// In en, this message translates to:
  /// **'Checking for app updates…'**
  String get updateCheckingOnLaunch;

  /// No description provided for @openAppLabel.
  ///
  /// In en, this message translates to:
  /// **'Open ShopStock'**
  String get openAppLabel;

  /// No description provided for @quitLabel.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get quitLabel;

  /// No description provided for @notifNewSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get notifNewSaleTitle;

  /// No description provided for @notifLowStockTitle.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get notifLowStockTitle;

  /// No description provided for @notifSaleBody.
  ///
  /// In en, this message translates to:
  /// **'{staff} sold {count, plural, =1{1 item} other{{count} items}} · {total} · {payment}'**
  String notifSaleBody(String staff, int count, String total, String payment);

  /// No description provided for @notifLowStockBody.
  ///
  /// In en, this message translates to:
  /// **'{name} · {count, plural, =0{Out of stock} =1{1 left} other{{count} left}}'**
  String notifLowStockBody(String name, int count);

  /// No description provided for @startWithWindows.
  ///
  /// In en, this message translates to:
  /// **'Start with Windows'**
  String get startWithWindows;

  /// No description provided for @startWithWindowsHelp.
  ///
  /// In en, this message translates to:
  /// **'Open ShopStock when this PC turns on.'**
  String get startWithWindowsHelp;

  /// No description provided for @startWithWindowsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the start-up setting.'**
  String get startWithWindowsFailed;

  /// No description provided for @startWithWindowsSaved.
  ///
  /// In en, this message translates to:
  /// **'Start-up setting saved.'**
  String get startWithWindowsSaved;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
