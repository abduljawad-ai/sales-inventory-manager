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
  /// **'IMEI / phone ID'**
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
  /// **'Please choose a saved customer for udhaar.'**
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

  /// No description provided for @navCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get navCustomers;

  /// No description provided for @customersTitle.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customersTitle;

  /// No description provided for @customersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Saved customer records, balances and history'**
  String get customersSubtitle;

  /// No description provided for @customersSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name, phone, CNIC, address or email'**
  String get customersSearchHint;

  /// No description provided for @customersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No customers yet. Add one to keep their history.'**
  String get customersEmpty;

  /// No description provided for @customersNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No customers match your search.'**
  String get customersNoMatches;

  /// No description provided for @addCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get addCustomer;

  /// No description provided for @newCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get newCustomerTitle;

  /// No description provided for @editCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit customer'**
  String get editCustomerTitle;

  /// No description provided for @customerNameRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Please enter the customer\'s name.'**
  String get customerNameRequiredMessage;

  /// No description provided for @customerCnicLabel.
  ///
  /// In en, this message translates to:
  /// **'CNIC (optional)'**
  String get customerCnicLabel;

  /// No description provided for @customerMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number (optional)'**
  String get customerMobileLabel;

  /// No description provided for @customerAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address (optional)'**
  String get customerAddressLabel;

  /// No description provided for @customerEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get customerEmailLabel;

  /// No description provided for @customerNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get customerNotesLabel;

  /// No description provided for @customerOpeningBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Opening balance (optional)'**
  String get customerOpeningBalanceLabel;

  /// No description provided for @customerSaved.
  ///
  /// In en, this message translates to:
  /// **'Customer saved.'**
  String get customerSaved;

  /// No description provided for @customerDeleted.
  ///
  /// In en, this message translates to:
  /// **'Customer deleted.'**
  String get customerDeleted;

  /// No description provided for @customerDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this customer?'**
  String get customerDeleteTitle;

  /// No description provided for @customerDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Only customers with no sales, payments or phones can be deleted.'**
  String get customerDeleteBody;

  /// No description provided for @customerHasHistory.
  ///
  /// In en, this message translates to:
  /// **'This customer has history and cannot be deleted.'**
  String get customerHasHistory;

  /// No description provided for @customerNotFound.
  ///
  /// In en, this message translates to:
  /// **'Customer not found.'**
  String get customerNotFound;

  /// No description provided for @customerUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown customer'**
  String get customerUnknown;

  /// No description provided for @customerFreeText.
  ///
  /// In en, this message translates to:
  /// **'Typed name'**
  String get customerFreeText;

  /// No description provided for @customerSavedBadge.
  ///
  /// In en, this message translates to:
  /// **'Saved customer'**
  String get customerSavedBadge;

  /// No description provided for @viewCustomerProfile.
  ///
  /// In en, this message translates to:
  /// **'Customer profile'**
  String get viewCustomerProfile;

  /// No description provided for @customerProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer profile'**
  String get customerProfileTitle;

  /// No description provided for @customerBalanceOwes.
  ///
  /// In en, this message translates to:
  /// **'Owes'**
  String get customerBalanceOwes;

  /// No description provided for @customerBalanceAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance'**
  String get customerBalanceAdvance;

  /// No description provided for @customerPaidUp.
  ///
  /// In en, this message translates to:
  /// **'All paid up'**
  String get customerPaidUp;

  /// No description provided for @customerTotalBusiness.
  ///
  /// In en, this message translates to:
  /// **'Total business'**
  String get customerTotalBusiness;

  /// No description provided for @customerOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get customerOpeningBalance;

  /// No description provided for @customerContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact details'**
  String get customerContactTitle;

  /// No description provided for @customerSalesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get customerSalesTitle;

  /// No description provided for @customerPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get customerPaymentsTitle;

  /// No description provided for @customerPhonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Phones'**
  String get customerPhonesTitle;

  /// No description provided for @customerPhonesBoughtTitle.
  ///
  /// In en, this message translates to:
  /// **'Phones bought from this customer'**
  String get customerPhonesBoughtTitle;

  /// No description provided for @customerPhonesSoldTitle.
  ///
  /// In en, this message translates to:
  /// **'Phones sold to this customer'**
  String get customerPhonesSoldTitle;

  /// No description provided for @customerNoSales.
  ///
  /// In en, this message translates to:
  /// **'No sales linked yet.'**
  String get customerNoSales;

  /// No description provided for @customerNoPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get customerNoPayments;

  /// No description provided for @customerNoPhones.
  ///
  /// In en, this message translates to:
  /// **'No phones bought or sold yet.'**
  String get customerNoPhones;

  /// No description provided for @customerPlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment plans and reminders'**
  String get customerPlansTitle;

  /// No description provided for @customerNoPlans.
  ///
  /// In en, this message translates to:
  /// **'No payment plans or reminder dates yet.'**
  String get customerNoPlans;

  /// No description provided for @saleEditCustomerButton.
  ///
  /// In en, this message translates to:
  /// **'Edit customer'**
  String get saleEditCustomerButton;

  /// No description provided for @customerSearchOrTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Search saved customers or type a name'**
  String get customerSearchOrTypeHint;

  /// No description provided for @customerUseTypedName.
  ///
  /// In en, this message translates to:
  /// **'Use this name without saving'**
  String get customerUseTypedName;

  /// No description provided for @customerTypedNameHelp.
  ///
  /// In en, this message translates to:
  /// **'This sale will show the typed name only. It is not linked to a saved customer.'**
  String get customerTypedNameHelp;

  /// No description provided for @customerPickSaved.
  ///
  /// In en, this message translates to:
  /// **'Choose saved customer'**
  String get customerPickSaved;

  /// No description provided for @customerUnknownHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to save as Unknown customer.'**
  String get customerUnknownHelp;

  /// No description provided for @customerInlineAdd.
  ///
  /// In en, this message translates to:
  /// **'Add new customer'**
  String get customerInlineAdd;

  /// No description provided for @customerPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer'**
  String get customerPickerTitle;

  /// No description provided for @customerPickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or phone'**
  String get customerPickerSearchHint;

  /// No description provided for @customerPickerOldStock.
  ///
  /// In en, this message translates to:
  /// **'Old stock / seller not recorded'**
  String get customerPickerOldStock;

  /// No description provided for @customerPickerNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No saved customers match.'**
  String get customerPickerNoMatches;

  /// No description provided for @customerPickerNoCustomers.
  ///
  /// In en, this message translates to:
  /// **'No saved customers yet.'**
  String get customerPickerNoCustomers;

  /// No description provided for @customerUpdateSaved.
  ///
  /// In en, this message translates to:
  /// **'Sale updated.'**
  String get customerUpdateSaved;

  /// No description provided for @customerUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update sale customer'**
  String get customerUpdateTitle;

  /// No description provided for @customerUpdateNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get customerUpdateNameLabel;

  /// No description provided for @customerUpdateNoSaved.
  ///
  /// In en, this message translates to:
  /// **'No saved customer (typed name or Unknown)'**
  String get customerUpdateNoSaved;

  /// No description provided for @customerNameOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'Type a name, press Enter to use it'**
  String get customerNameOptionalHint;

  /// No description provided for @newSaleButton.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get newSaleButton;

  /// No description provided for @newSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get newSaleTitle;

  /// No description provided for @newSaleSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search product by name, model or IMEI'**
  String get newSaleSearchHint;

  /// No description provided for @newSaleNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No products match your search.'**
  String get newSaleNoMatches;

  /// No description provided for @newSaleAddProduct.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get newSaleAddProduct;

  /// No description provided for @newSaleStepItems.
  ///
  /// In en, this message translates to:
  /// **'Add items'**
  String get newSaleStepItems;

  /// No description provided for @newSaleStepReview.
  ///
  /// In en, this message translates to:
  /// **'Review sale'**
  String get newSaleStepReview;

  /// No description provided for @newSaleItemsHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap a product to add it to this sale'**
  String get newSaleItemsHelp;

  /// No description provided for @newSaleReviewHelp.
  ///
  /// In en, this message translates to:
  /// **'Check the items and finish the sale'**
  String get newSaleReviewHelp;

  /// Button to move from adding items to reviewing the sale. {count} is the number of items in the cart.
  ///
  /// In en, this message translates to:
  /// **'Review sale ({count})'**
  String newSaleReviewButton(int count);

  /// No description provided for @newSaleBackToItems.
  ///
  /// In en, this message translates to:
  /// **'Back to items'**
  String get newSaleBackToItems;

  /// No description provided for @selectButton.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectButton;

  /// No description provided for @changeButton.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeButton;

  /// No description provided for @paymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentLabel;

  /// No description provided for @paymentChevronHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose how the customer paid'**
  String get paymentChevronHelp;

  /// No description provided for @completeSale.
  ///
  /// In en, this message translates to:
  /// **'Complete sale'**
  String get completeSale;

  /// No description provided for @completeSaleWithTotal.
  ///
  /// In en, this message translates to:
  /// **'Complete sale · {amount}'**
  String completeSaleWithTotal(String amount);

  /// Short confirmation shown after a sale is saved. {total} is the formatted total.
  ///
  /// In en, this message translates to:
  /// **'Sale saved, {total}'**
  String saleSavedWithTotal(String total);

  /// No description provided for @tapProductToAdd.
  ///
  /// In en, this message translates to:
  /// **'Tap a product to add it.'**
  String get tapProductToAdd;

  /// No description provided for @pickCustomerForCredit.
  ///
  /// In en, this message translates to:
  /// **'Pick a customer to record credit'**
  String get pickCustomerForCredit;

  /// No description provided for @topBuyersLabel.
  ///
  /// In en, this message translates to:
  /// **'Most frequent'**
  String get topBuyersLabel;

  /// No description provided for @searchCustomersHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or phone'**
  String get searchCustomersHint;

  /// Row shown when the typed customer name matches nobody. {name} is the typed text.
  ///
  /// In en, this message translates to:
  /// **'+ Add \'{name}\' as new customer'**
  String addNewCustomer(String name);

  /// No description provided for @itemsForCustomer.
  ///
  /// In en, this message translates to:
  /// **'{count} items for {name}'**
  String itemsForCustomer(int count, String name);

  /// No description provided for @itemsUnknownCustomer.
  ///
  /// In en, this message translates to:
  /// **'{count} items, Unknown customer'**
  String itemsUnknownCustomer(int count);

  /// Shown in red on the customer row when a saved customer has an outstanding balance.
  ///
  /// In en, this message translates to:
  /// **'owes {amount}'**
  String owesBalance(String amount);

  /// No description provided for @saleRefLabel.
  ///
  /// In en, this message translates to:
  /// **'Sale reference'**
  String get saleRefLabel;

  /// No description provided for @okButton.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get okButton;

  /// No description provided for @unknownCustomerLabel.
  ///
  /// In en, this message translates to:
  /// **'Unknown customer'**
  String get unknownCustomerLabel;

  /// No description provided for @savedCustomerLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved customer'**
  String get savedCustomerLabel;

  /// No description provided for @reminderDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Next reminder date (optional)'**
  String get reminderDateLabel;

  /// No description provided for @reminderNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder note (optional)'**
  String get reminderNoteLabel;

  /// No description provided for @pickDateButton.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get pickDateButton;

  /// No description provided for @clearDateButton.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get clearDateButton;

  /// No description provided for @downPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Down payment'**
  String get downPaymentLabel;

  /// No description provided for @downPaymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Down payment method'**
  String get downPaymentMethodLabel;

  /// No description provided for @downPaymentAtSale.
  ///
  /// In en, this message translates to:
  /// **'Down payment paid at sale'**
  String get downPaymentAtSale;

  /// No description provided for @udhaarFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get udhaarFilterAll;

  /// No description provided for @udhaarFilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get udhaarFilterOverdue;

  /// No description provided for @udhaarFilterDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get udhaarFilterDueToday;

  /// No description provided for @udhaarFilterUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get udhaarFilterUpcoming;

  /// No description provided for @udhaarFilterNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get udhaarFilterNoDate;

  /// No description provided for @udhaarNoFilterMatches.
  ///
  /// In en, this message translates to:
  /// **'No customers in this list.'**
  String get udhaarNoFilterMatches;

  /// No description provided for @udhaarDueOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get udhaarDueOverdue;

  /// No description provided for @udhaarDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get udhaarDueToday;

  /// No description provided for @udhaarDueInDays.
  ///
  /// In en, this message translates to:
  /// **'Due in {days} days'**
  String udhaarDueInDays(int days);

  /// No description provided for @udhaarDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Due tomorrow'**
  String get udhaarDueTomorrow;

  /// No description provided for @udhaarNextDue.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get udhaarNextDue;

  /// No description provided for @udhaarExtendDate.
  ///
  /// In en, this message translates to:
  /// **'Extend date'**
  String get udhaarExtendDate;

  /// No description provided for @udhaarExtendTitle.
  ///
  /// In en, this message translates to:
  /// **'Change next reminder date'**
  String get udhaarExtendTitle;

  /// No description provided for @udhaarExtendNewDateLabel.
  ///
  /// In en, this message translates to:
  /// **'New date'**
  String get udhaarExtendNewDateLabel;

  /// No description provided for @udhaarExtendNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get udhaarExtendNoteLabel;

  /// No description provided for @udhaarExtendSave.
  ///
  /// In en, this message translates to:
  /// **'Save reminder'**
  String get udhaarExtendSave;

  /// No description provided for @udhaarReminderSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminder date saved.'**
  String get udhaarReminderSaved;

  /// No description provided for @udhaarReminderDateMissing.
  ///
  /// In en, this message translates to:
  /// **'Please choose a date.'**
  String get udhaarReminderDateMissing;

  /// No description provided for @udhaarReminderHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder changes'**
  String get udhaarReminderHistoryTitle;

  /// No description provided for @udhaarReminderOldDate.
  ///
  /// In en, this message translates to:
  /// **'Old date'**
  String get udhaarReminderOldDate;

  /// No description provided for @udhaarReminderNewDate.
  ///
  /// In en, this message translates to:
  /// **'New date'**
  String get udhaarReminderNewDate;

  /// No description provided for @udhaarWhatsAppButton.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get udhaarWhatsAppButton;

  /// No description provided for @udhaarWhatsAppMessage.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}, this is a friendly reminder about the {amount} you owe. Please pay when you can. Thank you.'**
  String udhaarWhatsAppMessage(String name, String amount);

  /// No description provided for @udhaarWhatsAppFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open WhatsApp.'**
  String get udhaarWhatsAppFailed;

  /// No description provided for @udhaarPaymentDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment date'**
  String get udhaarPaymentDateLabel;

  /// No description provided for @notifUdhaarDueTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment reminder'**
  String get notifUdhaarDueTitle;

  /// No description provided for @notifUdhaarDueBody.
  ///
  /// In en, this message translates to:
  /// **'{name} · {amount} due'**
  String notifUdhaarDueBody(String name, String amount);

  /// No description provided for @emiPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment plan'**
  String get emiPlanTitle;

  /// No description provided for @emiPlansTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment plans'**
  String get emiPlansTitle;

  /// No description provided for @emiSetupToggle.
  ///
  /// In en, this message translates to:
  /// **'Set up monthly payments'**
  String get emiSetupToggle;

  /// No description provided for @emiSetupHelp.
  ///
  /// In en, this message translates to:
  /// **'Split the rest into monthly payments. Down payment is optional.'**
  String get emiSetupHelp;

  /// No description provided for @emiMonthsLabel.
  ///
  /// In en, this message translates to:
  /// **'How many monthly payments?'**
  String get emiMonthsLabel;

  /// No description provided for @emiFirstDueLabel.
  ///
  /// In en, this message translates to:
  /// **'First payment date'**
  String get emiFirstDueLabel;

  /// No description provided for @emiSchedulePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment schedule'**
  String get emiSchedulePreviewTitle;

  /// No description provided for @emiFinancedLabel.
  ///
  /// In en, this message translates to:
  /// **'To pay in monthly payments'**
  String get emiFinancedLabel;

  /// No description provided for @emiMonthlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Each month (about)'**
  String get emiMonthlyLabel;

  /// No description provided for @emiLastPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Last payment'**
  String get emiLastPaymentLabel;

  /// No description provided for @emiTotalPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Total price'**
  String get emiTotalPriceLabel;

  /// No description provided for @emiDownPaymentMethodRequired.
  ///
  /// In en, this message translates to:
  /// **'Please choose how the down payment was paid.'**
  String get emiDownPaymentMethodRequired;

  /// No description provided for @emiMonthsRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter how many monthly payments as a whole number.'**
  String get emiMonthsRequired;

  /// No description provided for @emiFirstDueRequired.
  ///
  /// In en, this message translates to:
  /// **'Please choose the first payment date.'**
  String get emiFirstDueRequired;

  /// No description provided for @emiDownPaymentTooBig.
  ///
  /// In en, this message translates to:
  /// **'Down payment must be less than the total.'**
  String get emiDownPaymentTooBig;

  /// No description provided for @emiDownPaymentInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter the down payment as a number.'**
  String get emiDownPaymentInvalid;

  /// No description provided for @emiPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get emiPaid;

  /// No description provided for @emiPartlyPaid.
  ///
  /// In en, this message translates to:
  /// **'Partly paid'**
  String get emiPartlyPaid;

  /// No description provided for @emiUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get emiUnpaid;

  /// No description provided for @emiOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get emiOverdue;

  /// No description provided for @emiDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get emiDueToday;

  /// No description provided for @emiUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get emiUpcoming;

  /// No description provided for @emiPaidEarly.
  ///
  /// In en, this message translates to:
  /// **'Paid early'**
  String get emiPaidEarly;

  /// No description provided for @emiPaidOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get emiPaidOnTime;

  /// No description provided for @emiPaidLate.
  ///
  /// In en, this message translates to:
  /// **'Paid late'**
  String get emiPaidLate;

  /// No description provided for @emiPaidLateDays.
  ///
  /// In en, this message translates to:
  /// **'Paid late by {days, plural, =1{1 day} other{{days} days}}'**
  String emiPaidLateDays(int days);

  /// No description provided for @emiPaidEarlyDays.
  ///
  /// In en, this message translates to:
  /// **'Paid early by {days, plural, =1{1 day} other{{days} days}}'**
  String emiPaidEarlyDays(int days);

  /// No description provided for @emiCancelledPlan.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get emiCancelledPlan;

  /// No description provided for @emiPlanPaidOff.
  ///
  /// In en, this message translates to:
  /// **'Paid off'**
  String get emiPlanPaidOff;

  /// No description provided for @emiActivePlan.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get emiActivePlan;

  /// No description provided for @emiPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get emiPaidLabel;

  /// No description provided for @emiRemainingLabel.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get emiRemainingLabel;

  /// No description provided for @emiDownPaymentLine.
  ///
  /// In en, this message translates to:
  /// **'Down payment'**
  String get emiDownPaymentLine;

  /// No description provided for @emiInstallmentNumber.
  ///
  /// In en, this message translates to:
  /// **'Payment {number}'**
  String emiInstallmentNumber(int number);

  /// No description provided for @emiEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit payment'**
  String get emiEditTitle;

  /// No description provided for @emiEditDueDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get emiEditDueDateLabel;

  /// No description provided for @emiEditAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get emiEditAmountLabel;

  /// No description provided for @emiEditAmountHelp.
  ///
  /// In en, this message translates to:
  /// **'The last unpaid payment adjusts automatically.'**
  String get emiEditAmountHelp;

  /// No description provided for @emiEditSave.
  ///
  /// In en, this message translates to:
  /// **'Save payment'**
  String get emiEditSave;

  /// No description provided for @emiEditSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment updated.'**
  String get emiEditSaved;

  /// No description provided for @emiEditLastHint.
  ///
  /// In en, this message translates to:
  /// **'This is the last unpaid payment. Its amount adjusts automatically.'**
  String get emiEditLastHint;

  /// No description provided for @emiEditAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter the amount as a number.'**
  String get emiEditAmountInvalid;

  /// No description provided for @emiEditAmountTooSmall.
  ///
  /// In en, this message translates to:
  /// **'The amount must be more than what is already paid.'**
  String get emiEditAmountTooSmall;

  /// No description provided for @emiEditDateRequired.
  ///
  /// In en, this message translates to:
  /// **'Please choose a due date.'**
  String get emiEditDateRequired;

  /// No description provided for @emiPushDatesButton.
  ///
  /// In en, this message translates to:
  /// **'Move all unpaid dates'**
  String get emiPushDatesButton;

  /// No description provided for @emiPushDatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Move all unpaid dates'**
  String get emiPushDatesTitle;

  /// No description provided for @emiPushDatesDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Move by how many days? (use minus to move earlier)'**
  String get emiPushDatesDaysLabel;

  /// No description provided for @emiPushDatesSave.
  ///
  /// In en, this message translates to:
  /// **'Move dates'**
  String get emiPushDatesSave;

  /// No description provided for @emiPushDatesSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment dates moved.'**
  String get emiPushDatesSaved;

  /// No description provided for @emiPushDaysRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter how many days.'**
  String get emiPushDaysRequired;

  /// No description provided for @emiPushDaysZero.
  ///
  /// In en, this message translates to:
  /// **'Please enter a number that is not zero.'**
  String get emiPushDaysZero;

  /// No description provided for @emiEmptySchedule.
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get emiEmptySchedule;

  /// No description provided for @emiPaymentAllocHint.
  ///
  /// In en, this message translates to:
  /// **'Payments go to the oldest unpaid payment first.'**
  String get emiPaymentAllocHint;

  /// No description provided for @emiCancelledHelp.
  ///
  /// In en, this message translates to:
  /// **'This payment plan was cancelled when the sale was cancelled.'**
  String get emiCancelledHelp;

  /// No description provided for @emiVoidBlocked.
  ///
  /// In en, this message translates to:
  /// **'This sale has EMI payments. Handle the refund before cancelling.'**
  String get emiVoidBlocked;

  /// No description provided for @emiPaidDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid on'**
  String get emiPaidDateLabel;

  /// No description provided for @emiEditGood.
  ///
  /// In en, this message translates to:
  /// **'Payment updated.'**
  String get emiEditGood;

  /// No description provided for @phoneIdLabel.
  ///
  /// In en, this message translates to:
  /// **'IMEI / phone ID'**
  String get phoneIdLabel;

  /// No description provided for @phoneIdRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the IMEI or phone ID.'**
  String get phoneIdRequired;

  /// No description provided for @phoneIdInStock.
  ///
  /// In en, this message translates to:
  /// **'This IMEI is already in stock.'**
  String get phoneIdInStock;

  /// No description provided for @phoneIdDuplicate.
  ///
  /// In en, this message translates to:
  /// **'That IMEI number is already used by another phone.'**
  String get phoneIdDuplicate;

  /// No description provided for @buybackTitle.
  ///
  /// In en, this message translates to:
  /// **'Buy this phone back'**
  String get buybackTitle;

  /// No description provided for @buybackHelp.
  ///
  /// In en, this message translates to:
  /// **'This phone was in stock before. Buying it back will add it to stock again and keep its full history.'**
  String get buybackHelp;

  /// No description provided for @buybackButton.
  ///
  /// In en, this message translates to:
  /// **'Save buy-back'**
  String get buybackButton;

  /// No description provided for @buybackSellerLabel.
  ///
  /// In en, this message translates to:
  /// **'Who brought this phone back?'**
  String get buybackSellerLabel;

  /// No description provided for @buybackLookupError.
  ///
  /// In en, this message translates to:
  /// **'Could not check that IMEI. Please try again.'**
  String get buybackLookupError;

  /// No description provided for @sellerLabel.
  ///
  /// In en, this message translates to:
  /// **'Bought from customer'**
  String get sellerLabel;

  /// No description provided for @sellerOldStock.
  ///
  /// In en, this message translates to:
  /// **'Old stock / seller not recorded'**
  String get sellerOldStock;

  /// No description provided for @sellerNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Seller not recorded'**
  String get sellerNotRecorded;

  /// No description provided for @phoneHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone history'**
  String get phoneHistoryTitle;

  /// No description provided for @phoneHistorySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search phone by IMEI, model or brand'**
  String get phoneHistorySearchHint;

  /// No description provided for @phoneHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No phones match your search.'**
  String get phoneHistoryEmpty;

  /// No description provided for @phoneHistoryNoEvents.
  ///
  /// In en, this message translates to:
  /// **'No history for this phone yet.'**
  String get phoneHistoryNoEvents;

  /// No description provided for @phoneHistoryBought.
  ///
  /// In en, this message translates to:
  /// **'Bought from {seller}'**
  String phoneHistoryBought(String seller);

  /// No description provided for @phoneHistoryBoughtBack.
  ///
  /// In en, this message translates to:
  /// **'Bought back from {seller}'**
  String phoneHistoryBoughtBack(String seller);

  /// No description provided for @phoneHistoryOldStock.
  ///
  /// In en, this message translates to:
  /// **'Added as old stock'**
  String get phoneHistoryOldStock;

  /// No description provided for @phoneHistorySold.
  ///
  /// In en, this message translates to:
  /// **'Sold to {buyer}'**
  String phoneHistorySold(String buyer);

  /// No description provided for @phoneHistoryUnknownBuyer.
  ///
  /// In en, this message translates to:
  /// **'Unknown customer'**
  String get phoneHistoryUnknownBuyer;

  /// No description provided for @phoneHistoryProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit {amount}'**
  String phoneHistoryProfit(String amount);

  /// No description provided for @phoneHistoryInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get phoneHistoryInStock;

  /// No description provided for @phoneHistorySoldOut.
  ///
  /// In en, this message translates to:
  /// **'Not in stock'**
  String get phoneHistorySoldOut;

  /// No description provided for @phoneHistoryCancelledSale.
  ///
  /// In en, this message translates to:
  /// **'Cancelled sale'**
  String get phoneHistoryCancelledSale;

  /// No description provided for @phoneHistoryOpenSale.
  ///
  /// In en, this message translates to:
  /// **'Open sale'**
  String get phoneHistoryOpenSale;

  /// No description provided for @phoneHistoryView.
  ///
  /// In en, this message translates to:
  /// **'View phone history'**
  String get phoneHistoryView;

  /// No description provided for @phoneHistoryProductLink.
  ///
  /// In en, this message translates to:
  /// **'Phone history'**
  String get phoneHistoryProductLink;

  /// No description provided for @phoneHistoryBuybackNote.
  ///
  /// In en, this message translates to:
  /// **'Bought back'**
  String get phoneHistoryBuybackNote;

  /// No description provided for @moreCustomersHelp.
  ///
  /// In en, this message translates to:
  /// **'Customer details, balances and history.'**
  String get moreCustomersHelp;

  /// No description provided for @morePhonesHelp.
  ///
  /// In en, this message translates to:
  /// **'Search phones by IMEI and see their full history.'**
  String get morePhonesHelp;

  /// No description provided for @buybackPlusNote.
  ///
  /// In en, this message translates to:
  /// **'Buying price was updated when this phone came back.'**
  String get buybackPlusNote;

  /// No description provided for @phoneHistoryPurchase.
  ///
  /// In en, this message translates to:
  /// **'Bought'**
  String get phoneHistoryPurchase;

  /// No description provided for @phoneHistorySale.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get phoneHistorySale;

  /// No description provided for @buybackLookupNotPhone.
  ///
  /// In en, this message translates to:
  /// **'This IMEI belongs to a different product, not a single phone.'**
  String get buybackLookupNotPhone;

  /// No description provided for @saleCustomerLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get saleCustomerLabel;

  /// No description provided for @phoneHistoryTitleShort.
  ///
  /// In en, this message translates to:
  /// **'Phone history'**
  String get phoneHistoryTitleShort;

  /// No description provided for @customerUdhaarLink.
  ///
  /// In en, this message translates to:
  /// **'Open udhaar'**
  String get customerUdhaarLink;

  /// No description provided for @customerProfileEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit customer'**
  String get customerProfileEditTitle;

  /// No description provided for @searchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchLabel;

  /// No description provided for @deleteButtonKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get deleteButtonKeep;

  /// No description provided for @dateTodayButton.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateTodayButton;

  /// No description provided for @phoneHistoryDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get phoneHistoryDateLabel;

  /// No description provided for @emiPlanCancelledNote.
  ///
  /// In en, this message translates to:
  /// **'Cancelled plan'**
  String get emiPlanCancelledNote;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @udhaarPaymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get udhaarPaymentMethodLabel;

  /// No description provided for @phoneHistoryBrandLabel.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get phoneHistoryBrandLabel;

  /// No description provided for @phoneHistoryNoPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone not found.'**
  String get phoneHistoryNoPhone;

  /// No description provided for @updateSaleButton.
  ///
  /// In en, this message translates to:
  /// **'Update sale'**
  String get updateSaleButton;

  /// No description provided for @clearCustomerButton.
  ///
  /// In en, this message translates to:
  /// **'Clear customer'**
  String get clearCustomerButton;

  /// No description provided for @customerPickButton.
  ///
  /// In en, this message translates to:
  /// **'Choose customer'**
  String get customerPickButton;

  /// No description provided for @emiPaymentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment} other{{count} payments}}'**
  String emiPaymentCount(int count);

  /// No description provided for @customerProfilePhoneMissing.
  ///
  /// In en, this message translates to:
  /// **'No phone number saved.'**
  String get customerProfilePhoneMissing;

  /// No description provided for @emiPaidOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid on {date}'**
  String emiPaidOnLabel(String date);

  /// No description provided for @phoneHistoryViewSale.
  ///
  /// In en, this message translates to:
  /// **'View sale'**
  String get phoneHistoryViewSale;

  /// No description provided for @saleCustomerPickerChange.
  ///
  /// In en, this message translates to:
  /// **'Change customer'**
  String get saleCustomerPickerChange;

  /// No description provided for @customerFormHelp.
  ///
  /// In en, this message translates to:
  /// **'Fill in what you know. Only the name is required.'**
  String get customerFormHelp;

  /// No description provided for @customerListBalanceOwes.
  ///
  /// In en, this message translates to:
  /// **'Owes {amount}'**
  String customerListBalanceOwes(String amount);

  /// No description provided for @customerListBalanceAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance {amount}'**
  String customerListBalanceAdvance(String amount);

  /// No description provided for @emiStartDateHint.
  ///
  /// In en, this message translates to:
  /// **'The first payment date is when the first monthly payment is due.'**
  String get emiStartDateHint;

  /// No description provided for @emiMonthsMax.
  ///
  /// In en, this message translates to:
  /// **'Please enter 120 monthly payments or fewer.'**
  String get emiMonthsMax;

  /// No description provided for @emiPushDaysRange.
  ///
  /// In en, this message translates to:
  /// **'Please enter between -3650 and 3650 days.'**
  String get emiPushDaysRange;

  /// No description provided for @emiPushDaysHelp.
  ///
  /// In en, this message translates to:
  /// **'Use a minus number to move dates earlier (for example -7).'**
  String get emiPushDaysHelp;

  /// No description provided for @customerContactEmpty.
  ///
  /// In en, this message translates to:
  /// **'No contact details saved.'**
  String get customerContactEmpty;

  /// No description provided for @phoneHistoryNoPhonesYet.
  ///
  /// In en, this message translates to:
  /// **'No used phones yet.'**
  String get phoneHistoryNoPhonesYet;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountTitle;

  /// No description provided for @accountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your profile, password and sign out.'**
  String get accountSubtitle;

  /// No description provided for @accountMenu.
  ///
  /// In en, this message translates to:
  /// **'Account menu'**
  String get accountMenu;

  /// No description provided for @accountSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Account settings'**
  String get accountSettingsTitle;

  /// No description provided for @moreAccountTileHelp.
  ///
  /// In en, this message translates to:
  /// **'Change your password or sign out.'**
  String get moreAccountTileHelp;

  /// No description provided for @accountSecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get accountSecurityTitle;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordHelp.
  ///
  /// In en, this message translates to:
  /// **'Set a new password for signing in.'**
  String get changePasswordHelp;

  /// No description provided for @changePasswordButton.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePasswordButton;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Type new password again'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Those passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @passwordChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change your password. Please try again.'**
  String get passwordChangeFailed;

  /// No description provided for @collapseSidebar.
  ///
  /// In en, this message translates to:
  /// **'Minimize menu'**
  String get collapseSidebar;

  /// No description provided for @expandSidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand menu'**
  String get expandSidebar;

  /// No description provided for @brandName.
  ///
  /// In en, this message translates to:
  /// **'MobiTrack'**
  String get brandName;

  /// No description provided for @roleAdminLabel.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdminLabel;

  /// No description provided for @roleEmployeePosLabel.
  ///
  /// In en, this message translates to:
  /// **'Employee POS'**
  String get roleEmployeePosLabel;

  /// No description provided for @navSalesActivity.
  ///
  /// In en, this message translates to:
  /// **'Sales activity'**
  String get navSalesActivity;

  /// No description provided for @navInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get navInventory;

  /// No description provided for @navUdhaarCredits.
  ///
  /// In en, this message translates to:
  /// **'Udhar (credits)'**
  String get navUdhaarCredits;

  /// No description provided for @navEmployees.
  ///
  /// In en, this message translates to:
  /// **'Employees'**
  String get navEmployees;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @reportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Financial summary and category analytics'**
  String get reportsSubtitle;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navMyShift.
  ///
  /// In en, this message translates to:
  /// **'My shift'**
  String get navMyShift;

  /// No description provided for @navNewSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get navNewSale;

  /// No description provided for @navStockLookup.
  ///
  /// In en, this message translates to:
  /// **'Stock lookup'**
  String get navStockLookup;

  /// No description provided for @navUdharLookup.
  ///
  /// In en, this message translates to:
  /// **'Udhar lookup'**
  String get navUdharLookup;

  /// No description provided for @topSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search devices, staff, sales'**
  String get topSearchHint;

  /// No description provided for @topSearchEmployeeHint.
  ///
  /// In en, this message translates to:
  /// **'Scan IMEI or search product price...'**
  String get topSearchEmployeeHint;

  /// No description provided for @topSearchInvoiceHint.
  ///
  /// In en, this message translates to:
  /// **'Search invoice # or customer...'**
  String get topSearchInvoiceHint;

  /// No description provided for @terminalOnline.
  ///
  /// In en, this message translates to:
  /// **'POS-01 · Online'**
  String get terminalOnline;

  /// No description provided for @terminalConnecting.
  ///
  /// In en, this message translates to:
  /// **'POS-01 · Connecting…'**
  String get terminalConnecting;

  /// No description provided for @terminalOffline.
  ///
  /// In en, this message translates to:
  /// **'POS-01 · Offline'**
  String get terminalOffline;

  /// No description provided for @terminalCompactOnline.
  ///
  /// In en, this message translates to:
  /// **'POS-01'**
  String get terminalCompactOnline;

  /// No description provided for @liveLabel.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get liveLabel;

  /// No description provided for @viewAllLabel.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAllLabel;

  /// No description provided for @viewAllWithCount.
  ///
  /// In en, this message translates to:
  /// **'View all ({count})'**
  String viewAllWithCount(Object count);

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @comingSoonMessage.
  ///
  /// In en, this message translates to:
  /// **'This feature is coming soon.'**
  String get comingSoonMessage;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this data. Please try again.'**
  String get loadFailed;

  /// No description provided for @todayNetProfit.
  ///
  /// In en, this message translates to:
  /// **'Today\'s net profit'**
  String get todayNetProfit;

  /// No description provided for @udharOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Udhar outstanding'**
  String get udharOutstanding;

  /// No description provided for @liveSalesTitle.
  ///
  /// In en, this message translates to:
  /// **'Live sales'**
  String get liveSalesTitle;

  /// No description provided for @liveSalesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Latest entries from all terminals'**
  String get liveSalesSubtitle;

  /// No description provided for @udharDueSoon.
  ///
  /// In en, this message translates to:
  /// **'Udhar due soon'**
  String get udharDueSoon;

  /// No description provided for @noUdharDue.
  ///
  /// In en, this message translates to:
  /// **'No udhar due soon.'**
  String get noUdharDue;

  /// No description provided for @lowStockRestock.
  ///
  /// In en, this message translates to:
  /// **'Restock'**
  String get lowStockRestock;

  /// No description provided for @employeeLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'Employee leaderboard'**
  String get employeeLeaderboard;

  /// No description provided for @noSalesTodayShort.
  ///
  /// In en, this message translates to:
  /// **'No sales yet today'**
  String get noSalesTodayShort;

  /// No description provided for @colTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get colTime;

  /// No description provided for @colEmployee.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get colEmployee;

  /// No description provided for @colItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get colItem;

  /// No description provided for @colCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get colCost;

  /// No description provided for @colSold.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get colSold;

  /// No description provided for @colProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get colProfit;

  /// No description provided for @colPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get colPayment;

  /// No description provided for @colSku.
  ///
  /// In en, this message translates to:
  /// **'SKU'**
  String get colSku;

  /// No description provided for @colCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get colCategory;

  /// No description provided for @colPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get colPrice;

  /// No description provided for @colStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get colStock;

  /// No description provided for @colAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get colAction;

  /// No description provided for @stockValuation.
  ///
  /// In en, this message translates to:
  /// **'Stock valuation'**
  String get stockValuation;

  /// No description provided for @phonesInStock.
  ///
  /// In en, this message translates to:
  /// **'Phones in stock'**
  String get phonesInStock;

  /// No description provided for @outOfStockTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStockTitle;

  /// No description provided for @filterAllItems.
  ///
  /// In en, this message translates to:
  /// **'All items'**
  String get filterAllItems;

  /// No description provided for @filterPhones.
  ///
  /// In en, this message translates to:
  /// **'Phones'**
  String get filterPhones;

  /// No description provided for @filterSpareParts.
  ///
  /// In en, this message translates to:
  /// **'Spare parts'**
  String get filterSpareParts;

  /// No description provided for @filterAccessories.
  ///
  /// In en, this message translates to:
  /// **'Accessories'**
  String get filterAccessories;

  /// No description provided for @filterLowStockCount.
  ///
  /// In en, this message translates to:
  /// **'Low stock ({count})'**
  String filterLowStockCount(Object count);

  /// No description provided for @sortLowestStock.
  ///
  /// In en, this message translates to:
  /// **'Lowest stock first'**
  String get sortLowestStock;

  /// No description provided for @sortHighestValue.
  ///
  /// In en, this message translates to:
  /// **'Highest value'**
  String get sortHighestValue;

  /// No description provided for @sortRecentlyUpdated.
  ///
  /// In en, this message translates to:
  /// **'Recently updated'**
  String get sortRecentlyUpdated;

  /// No description provided for @restockLowAction.
  ///
  /// In en, this message translates to:
  /// **'Restock low'**
  String get restockLowAction;

  /// No description provided for @addStockButton.
  ///
  /// In en, this message translates to:
  /// **'Add stock'**
  String get addStockButton;

  /// No description provided for @backToInventory.
  ///
  /// In en, this message translates to:
  /// **'Back to inventory'**
  String get backToInventory;

  /// No description provided for @addStockTitle.
  ///
  /// In en, this message translates to:
  /// **'Add stock'**
  String get addStockTitle;

  /// No description provided for @addStockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a new item or top up an existing one'**
  String get addStockSubtitle;

  /// No description provided for @itemDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Item details'**
  String get itemDetailsTitle;

  /// No description provided for @pricingQuantityTitle.
  ///
  /// In en, this message translates to:
  /// **'Pricing & quantity'**
  String get pricingQuantityTitle;

  /// No description provided for @saveAndAddStock.
  ///
  /// In en, this message translates to:
  /// **'Save & add stock'**
  String get saveAndAddStock;

  /// No description provided for @lowStockQuickFill.
  ///
  /// In en, this message translates to:
  /// **'Low stock quick-fill'**
  String get lowStockQuickFill;

  /// No description provided for @recentStockReceipts.
  ///
  /// In en, this message translates to:
  /// **'Recent stock receipts'**
  String get recentStockReceipts;

  /// No description provided for @noRecentReceipts.
  ///
  /// In en, this message translates to:
  /// **'No recent stock receipts yet.'**
  String get noRecentReceipts;

  /// No description provided for @salesLedgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales ledger'**
  String get salesLedgerTitle;

  /// No description provided for @grossSales.
  ///
  /// In en, this message translates to:
  /// **'Gross sales'**
  String get grossSales;

  /// No description provided for @netProfitLabel.
  ///
  /// In en, this message translates to:
  /// **'Net profit'**
  String get netProfitLabel;

  /// No description provided for @totalOrders.
  ///
  /// In en, this message translates to:
  /// **'Total orders'**
  String get totalOrders;

  /// No description provided for @udharBilled.
  ///
  /// In en, this message translates to:
  /// **'Udhar billed'**
  String get udharBilled;

  /// No description provided for @recordPaymentButton.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get recordPaymentButton;

  /// No description provided for @newCreditButton.
  ///
  /// In en, this message translates to:
  /// **'New credit'**
  String get newCreditButton;

  /// No description provided for @creditLedgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Credit ledger'**
  String get creditLedgerTitle;

  /// No description provided for @totalOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Total outstanding'**
  String get totalOutstanding;

  /// No description provided for @dueThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Due this week'**
  String get dueThisWeek;

  /// No description provided for @collectedToday.
  ///
  /// In en, this message translates to:
  /// **'Collected today'**
  String get collectedToday;

  /// No description provided for @customerCol.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerCol;

  /// No description provided for @phoneCol.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneCol;

  /// No description provided for @dueDateCol.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDateCol;

  /// No description provided for @balanceCol.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balanceCol;

  /// No description provided for @statusCol.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusCol;

  /// No description provided for @collectButton.
  ///
  /// In en, this message translates to:
  /// **'Collect'**
  String get collectButton;

  /// No description provided for @remindButton.
  ///
  /// In en, this message translates to:
  /// **'Remind'**
  String get remindButton;

  /// No description provided for @recentRepayments.
  ///
  /// In en, this message translates to:
  /// **'Recent repayments'**
  String get recentRepayments;

  /// No description provided for @last7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get last7Days;

  /// No description provided for @noRecentRepayments.
  ///
  /// In en, this message translates to:
  /// **'No repayments in the last 7 days.'**
  String get noRecentRepayments;

  /// No description provided for @daysOverdueLabel.
  ///
  /// In en, this message translates to:
  /// **'{days} days overdue'**
  String daysOverdueLabel(Object days);

  /// No description provided for @dueInDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Due in {days} days'**
  String dueInDaysLabel(Object days);

  /// No description provided for @upcomingLabel.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcomingLabel;

  /// No description provided for @scheduledLabel.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get scheduledLabel;

  /// No description provided for @noDueDateLabel.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDueDateLabel;

  /// No description provided for @dueTodayShort.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get dueTodayShort;

  /// No description provided for @dueTomorrowLabel.
  ///
  /// In en, this message translates to:
  /// **'Due tomorrow'**
  String get dueTomorrowLabel;

  /// No description provided for @addStaffButton.
  ///
  /// In en, this message translates to:
  /// **'Add staff'**
  String get addStaffButton;

  /// No description provided for @activeStaff.
  ///
  /// In en, this message translates to:
  /// **'Active staff'**
  String get activeStaff;

  /// No description provided for @topPerformer.
  ///
  /// In en, this message translates to:
  /// **'Top performer'**
  String get topPerformer;

  /// No description provided for @totalItemsSold.
  ///
  /// In en, this message translates to:
  /// **'Total items sold'**
  String get totalItemsSold;

  /// No description provided for @avgPerStaff.
  ///
  /// In en, this message translates to:
  /// **'Avg. per staff'**
  String get avgPerStaff;

  /// No description provided for @staffDirectory.
  ///
  /// In en, this message translates to:
  /// **'Staff directory'**
  String get staffDirectory;

  /// No description provided for @colRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get colRole;

  /// No description provided for @colTerminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get colTerminal;

  /// No description provided for @colItemsSold.
  ///
  /// In en, this message translates to:
  /// **'Items sold'**
  String get colItemsSold;

  /// No description provided for @colTodaysSales.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get colTodaysSales;

  /// No description provided for @manageButton.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manageButton;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @downloadPdf.
  ///
  /// In en, this message translates to:
  /// **'Download PDF'**
  String get downloadPdf;

  /// No description provided for @monthlyRevenue.
  ///
  /// In en, this message translates to:
  /// **'Monthly revenue'**
  String get monthlyRevenue;

  /// No description provided for @monthlyNetProfit.
  ///
  /// In en, this message translates to:
  /// **'Monthly net profit'**
  String get monthlyNetProfit;

  /// No description provided for @phonesVsParts.
  ///
  /// In en, this message translates to:
  /// **'Phones vs parts'**
  String get phonesVsParts;

  /// No description provided for @udharRecovery.
  ///
  /// In en, this message translates to:
  /// **'Udhar recovery'**
  String get udharRecovery;

  /// No description provided for @sevenDaySalesProfit.
  ///
  /// In en, this message translates to:
  /// **'7-day sales & profit'**
  String get sevenDaySalesProfit;

  /// No description provided for @statementDailySubtitle.
  ///
  /// In en, this message translates to:
  /// **'PDF · transactions and totals'**
  String get statementDailySubtitle;

  /// No description provided for @statementUdharSubtitle.
  ///
  /// In en, this message translates to:
  /// **'CSV · open credit accounts'**
  String get statementUdharSubtitle;

  /// No description provided for @statementInventorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'CSV · stock valuation'**
  String get statementInventorySubtitle;

  /// No description provided for @savedStatements.
  ///
  /// In en, this message translates to:
  /// **'Saved statements'**
  String get savedStatements;

  /// No description provided for @dailyClosingPdf.
  ///
  /// In en, this message translates to:
  /// **'Daily closing PDF'**
  String get dailyClosingPdf;

  /// No description provided for @udharAgingCsv.
  ///
  /// In en, this message translates to:
  /// **'Udhar aging summary CSV'**
  String get udharAgingCsv;

  /// No description provided for @inventoryValuationCsv.
  ///
  /// In en, this message translates to:
  /// **'Inventory valuation CSV'**
  String get inventoryValuationCsv;

  /// No description provided for @downloadLabel.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadLabel;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @shopProfile.
  ///
  /// In en, this message translates to:
  /// **'Shop profile'**
  String get shopProfile;

  /// No description provided for @contactPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact phone'**
  String get contactPhoneLabel;

  /// No description provided for @storeAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Store address'**
  String get storeAddressLabel;

  /// No description provided for @currencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// No description provided for @invoicePrefixLabel.
  ///
  /// In en, this message translates to:
  /// **'Invoice prefix'**
  String get invoicePrefixLabel;

  /// No description provided for @alertsAutomation.
  ///
  /// In en, this message translates to:
  /// **'Alerts & automation'**
  String get alertsAutomation;

  /// No description provided for @lowStockAlerts.
  ///
  /// In en, this message translates to:
  /// **'Low stock alerts'**
  String get lowStockAlerts;

  /// No description provided for @udharDueReminders.
  ///
  /// In en, this message translates to:
  /// **'Udhar due reminders'**
  String get udharDueReminders;

  /// No description provided for @dailyClosingSummary.
  ///
  /// In en, this message translates to:
  /// **'Daily closing summary'**
  String get dailyClosingSummary;

  /// No description provided for @connectedTerminals.
  ///
  /// In en, this message translates to:
  /// **'Connected terminals'**
  String get connectedTerminals;

  /// No description provided for @terminalMainCounter.
  ///
  /// In en, this message translates to:
  /// **'POS-01 · Main Counter'**
  String get terminalMainCounter;

  /// No description provided for @onlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get onlineLabel;

  /// No description provided for @terminalAssignedTo.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {name}'**
  String terminalAssignedTo(Object name);

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}'**
  String greetingMorning(Object name);

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon, {name}'**
  String greetingAfternoon(Object name);

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}'**
  String greetingEvening(Object name);

  /// No description provided for @shiftMeta.
  ///
  /// In en, this message translates to:
  /// **'Counter POS-01 · {role}'**
  String shiftMeta(Object role);

  /// No description provided for @closeShift.
  ///
  /// In en, this message translates to:
  /// **'Close shift'**
  String get closeShift;

  /// No description provided for @dailyTarget.
  ///
  /// In en, this message translates to:
  /// **'Daily target'**
  String get dailyTarget;

  /// No description provided for @targetNotSet.
  ///
  /// In en, this message translates to:
  /// **'No target set'**
  String get targetNotSet;

  /// No description provided for @cashInDrawer.
  ///
  /// In en, this message translates to:
  /// **'Cash in drawer'**
  String get cashInDrawer;

  /// No description provided for @quickStockCheck.
  ///
  /// In en, this message translates to:
  /// **'Quick price & stock check'**
  String get quickStockCheck;

  /// No description provided for @filterItemOrSkuHint.
  ///
  /// In en, this message translates to:
  /// **'Filter item or SKU...'**
  String get filterItemOrSkuHint;

  /// No description provided for @billButton.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get billButton;

  /// No description provided for @myRecentSales.
  ///
  /// In en, this message translates to:
  /// **'My recent sales'**
  String get myRecentSales;

  /// No description provided for @noRecentSales.
  ///
  /// In en, this message translates to:
  /// **'No sales yet today.'**
  String get noRecentSales;

  /// No description provided for @noStockMatches.
  ///
  /// In en, this message translates to:
  /// **'No items match your search.'**
  String get noStockMatches;

  /// No description provided for @totalSalesToday.
  ///
  /// In en, this message translates to:
  /// **'Total sales today'**
  String get totalSalesToday;

  /// No description provided for @cashCollected.
  ///
  /// In en, this message translates to:
  /// **'Cash collected'**
  String get cashCollected;

  /// No description provided for @cardEasyPaisa.
  ///
  /// In en, this message translates to:
  /// **'Card & EasyPaisa'**
  String get cardEasyPaisa;

  /// No description provided for @udharBilledCount.
  ///
  /// In en, this message translates to:
  /// **'{count} credit invoices'**
  String udharBilledCount(Object count);

  /// No description provided for @filterInvoiceItemCustomerHint.
  ///
  /// In en, this message translates to:
  /// **'Filter invoice, item, or customer...'**
  String get filterInvoiceItemCustomerHint;

  /// No description provided for @allPaymentsFilter.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allPaymentsFilter;

  /// No description provided for @paymentCashLabel.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentCashLabel;

  /// No description provided for @paymentCardLabel.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get paymentCardLabel;

  /// No description provided for @paymentEasyPaisaLabel.
  ///
  /// In en, this message translates to:
  /// **'EasyPaisa'**
  String get paymentEasyPaisaLabel;

  /// No description provided for @paymentUdharLabel.
  ///
  /// In en, this message translates to:
  /// **'Udhar'**
  String get paymentUdharLabel;

  /// No description provided for @availableSkus.
  ///
  /// In en, this message translates to:
  /// **'Available SKUs'**
  String get availableSkus;

  /// No description provided for @shelfBinCol.
  ///
  /// In en, this message translates to:
  /// **'Shelf/Bin'**
  String get shelfBinCol;

  /// No description provided for @retailPriceCol.
  ///
  /// In en, this message translates to:
  /// **'Retail price'**
  String get retailPriceCol;

  /// No description provided for @unavailableButton.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailableButton;

  /// No description provided for @stockLookupTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock lookup'**
  String get stockLookupTitle;

  /// No description provided for @stockLookupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Check retail prices and counter stock'**
  String get stockLookupSubtitle;

  /// No description provided for @udharLookupTitle.
  ///
  /// In en, this message translates to:
  /// **'Udhar lookup'**
  String get udharLookupTitle;

  /// No description provided for @udharLookupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Check credit accounts and follow up'**
  String get udharLookupSubtitle;

  /// No description provided for @totalStoreUdhar.
  ///
  /// In en, this message translates to:
  /// **'Total store Udhar'**
  String get totalStoreUdhar;

  /// No description provided for @allAccountsFilter.
  ///
  /// In en, this message translates to:
  /// **'All accounts'**
  String get allAccountsFilter;

  /// No description provided for @dueSoonFilter.
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get dueSoonFilter;

  /// No description provided for @clearedFilter.
  ///
  /// In en, this message translates to:
  /// **'Cleared'**
  String get clearedFilter;

  /// No description provided for @lastInvoiceCol.
  ///
  /// In en, this message translates to:
  /// **'Last invoice'**
  String get lastInvoiceCol;

  /// No description provided for @balanceDueCol.
  ///
  /// In en, this message translates to:
  /// **'Balance due'**
  String get balanceDueCol;

  /// No description provided for @receiveButton.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get receiveButton;

  /// No description provided for @udharLookupRestricted.
  ///
  /// In en, this message translates to:
  /// **'Udhar details are managed by the owner.'**
  String get udharLookupRestricted;

  /// No description provided for @udharLookupRestrictedBody.
  ///
  /// In en, this message translates to:
  /// **'Ask the owner to collect a payment or share account details.'**
  String get udharLookupRestrictedBody;

  /// No description provided for @cashierLabel.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get cashierLabel;

  /// No description provided for @liveSaleJustNow.
  ///
  /// In en, this message translates to:
  /// **'Live sale · just now'**
  String get liveSaleJustNow;

  /// No description provided for @dismissLabel.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissLabel;

  /// No description provided for @viewInvoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'View invoice'**
  String get viewInvoiceLabel;

  /// No description provided for @itemSoldBy.
  ///
  /// In en, this message translates to:
  /// **'{staff} sold {item}'**
  String itemSoldBy(Object item, Object staff);

  /// No description provided for @newInvoiceBadge.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newInvoiceBadge;

  /// No description provided for @itemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemNameLabel;

  /// No description provided for @autoButton.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get autoButton;

  /// No description provided for @quantityToAddLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity to add'**
  String get quantityToAddLabel;

  /// No description provided for @lowStockAlertAt.
  ///
  /// In en, this message translates to:
  /// **'Low-stock alert at'**
  String get lowStockAlertAt;

  /// No description provided for @costPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Cost price'**
  String get costPriceLabel;

  /// No description provided for @estimatedProfit.
  ///
  /// In en, this message translates to:
  /// **'Estimated profit'**
  String get estimatedProfit;

  /// No description provided for @totalIntakeCost.
  ///
  /// In en, this message translates to:
  /// **'Total intake cost'**
  String get totalIntakeCost;

  /// No description provided for @supplierLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplierLabel;

  /// No description provided for @invoiceRefLabel.
  ///
  /// In en, this message translates to:
  /// **'Invoice / Ref'**
  String get invoiceRefLabel;

  /// No description provided for @imeiBatchLabel.
  ///
  /// In en, this message translates to:
  /// **'IMEI / batch'**
  String get imeiBatchLabel;

  /// No description provided for @employeeShiftSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Today · Counter POS-01'**
  String get employeeShiftSubtitle;

  /// No description provided for @colInvoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get colInvoice;

  /// No description provided for @colItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get colItems;

  /// No description provided for @colCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get colCustomer;

  /// No description provided for @colAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get colAmount;

  /// No description provided for @colDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get colDueDate;

  /// No description provided for @colBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get colBalance;

  /// No description provided for @colStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get colStatus;

  /// No description provided for @colSkuShort.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get colSkuShort;

  /// No description provided for @colShelf.
  ///
  /// In en, this message translates to:
  /// **'Shelf/Bin'**
  String get colShelf;

  /// No description provided for @colRetail.
  ///
  /// In en, this message translates to:
  /// **'Retail'**
  String get colRetail;

  /// No description provided for @colValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get colValue;

  /// No description provided for @itemsCountShort.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String itemsCountShort(Object count);

  /// No description provided for @unitsCountShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unit} other{{count} units}}'**
  String unitsCountShort(num count);

  /// No description provided for @noLowStock.
  ///
  /// In en, this message translates to:
  /// **'Nothing is low on stock.'**
  String get noLowStock;

  /// No description provided for @noDueThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Nothing due this week.'**
  String get noDueThisWeek;

  /// No description provided for @noOverdue.
  ///
  /// In en, this message translates to:
  /// **'Nothing overdue.'**
  String get noOverdue;

  /// No description provided for @lowStockAlertCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String lowStockAlertCount(Object count);

  /// No description provided for @pendingAccounts.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String pendingAccounts(Object count);

  /// No description provided for @salesProfitChartSummary.
  ///
  /// In en, this message translates to:
  /// **'Gross sales vs net profit for the last 7 days'**
  String get salesProfitChartSummary;

  /// No description provided for @netProfitShort.
  ///
  /// In en, this message translates to:
  /// **'Net profit'**
  String get netProfitShort;

  /// No description provided for @grossShort.
  ///
  /// In en, this message translates to:
  /// **'Gross'**
  String get grossShort;

  /// No description provided for @noReportData.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period yet.'**
  String get noReportData;

  /// No description provided for @changeTheme.
  ///
  /// In en, this message translates to:
  /// **'Switch theme'**
  String get changeTheme;

  /// No description provided for @accountMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Account menu'**
  String get accountMenuTitle;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @brandDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get brandDashboardTitle;

  /// No description provided for @inventorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Phones, spare parts & accessories stock levels'**
  String get inventorySubtitle;

  /// No description provided for @costValueAcrossSkus.
  ///
  /// In en, this message translates to:
  /// **'Cost value across {count} SKUs'**
  String costValueAcrossSkus(Object count);

  /// No description provided for @modelsAvailable.
  ///
  /// In en, this message translates to:
  /// **'{count} models available'**
  String modelsAvailable(Object count);

  /// No description provided for @reorderRecommended.
  ///
  /// In en, this message translates to:
  /// **'Reorder recommended'**
  String get reorderRecommended;

  /// No description provided for @urgentRestockNeeded.
  ///
  /// In en, this message translates to:
  /// **'Urgent restock needed'**
  String get urgentRestockNeeded;

  /// No description provided for @activeStaffCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active staff'**
  String activeStaffCount(Object count);

  /// No description provided for @topPerformerName.
  ///
  /// In en, this message translates to:
  /// **'{name} today'**
  String topPerformerName(Object name);

  /// No description provided for @avgPerStaffValue.
  ///
  /// In en, this message translates to:
  /// **'{amount} per staff'**
  String avgPerStaffValue(Object amount);

  /// No description provided for @colAvgPerStaff.
  ///
  /// In en, this message translates to:
  /// **'Avg / staff'**
  String get colAvgPerStaff;

  /// No description provided for @colTodaySales.
  ///
  /// In en, this message translates to:
  /// **'Today sales'**
  String get colTodaySales;

  /// No description provided for @noStaffPerformance.
  ///
  /// In en, this message translates to:
  /// **'No staff sales yet today.'**
  String get noStaffPerformance;

  /// No description provided for @noTopPerformer.
  ///
  /// In en, this message translates to:
  /// **'No sales yet today'**
  String get noTopPerformer;

  /// No description provided for @salesTransactionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction} other{{count} transactions}}'**
  String salesTransactionsCount(num count);

  /// No description provided for @creditSalesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 credit sale today} other{{count} credit sales today}}'**
  String creditSalesCount(num count);

  /// No description provided for @receivedStock.
  ///
  /// In en, this message translates to:
  /// **'Stock received.'**
  String get receivedStock;

  /// No description provided for @stockQuickFillSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Click an item to load its details'**
  String get stockQuickFillSubtitle;

  /// No description provided for @recentestReceiptsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Latest stock additions'**
  String get recentestReceiptsSubtitle;

  /// No description provided for @estimatedUnitProfit.
  ///
  /// In en, this message translates to:
  /// **'Estimated unit profit'**
  String get estimatedUnitProfit;

  /// No description provided for @perUnitProfitSummary.
  ///
  /// In en, this message translates to:
  /// **'+{amount} per unit ({percent}% margin)'**
  String perUnitProfitSummary(Object amount, Object percent);

  /// No description provided for @stockIntake.
  ///
  /// In en, this message translates to:
  /// **'Add stock'**
  String get stockIntake;

  /// No description provided for @backToDashboard.
  ///
  /// In en, this message translates to:
  /// **'Back to Dashboard'**
  String get backToDashboard;

  /// No description provided for @cashierNameSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cashier: {name} · Select phones, spare parts, or accessories to bill'**
  String cashierNameSubtitle(Object name);

  /// No description provided for @holdBill.
  ///
  /// In en, this message translates to:
  /// **'Hold bill'**
  String get holdBill;

  /// No description provided for @clearBill.
  ///
  /// In en, this message translates to:
  /// **'Clear bill'**
  String get clearBill;

  /// No description provided for @kindPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get kindPhone;

  /// No description provided for @kindSparePart.
  ///
  /// In en, this message translates to:
  /// **'Spare part'**
  String get kindSparePart;

  /// No description provided for @kindAccessory.
  ///
  /// In en, this message translates to:
  /// **'Accessory'**
  String get kindAccessory;

  /// No description provided for @salesActivitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'All terminal transactions · {date}'**
  String salesActivitySubtitle(Object date);

  /// No description provided for @salesLedgerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Filter by payment method, staff member, or item'**
  String get salesLedgerSubtitle;

  /// No description provided for @netMarginFooter.
  ///
  /// In en, this message translates to:
  /// **'{percent}% average margin'**
  String netMarginFooter(Object percent);

  /// No description provided for @ordersCountFooter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 order} other{{count} orders}}'**
  String ordersCountFooter(num count);

  /// No description provided for @mySalesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s shift invoices by {name} · Counter POS-01'**
  String mySalesSubtitle(Object name);

  /// No description provided for @itemsAndInvoices.
  ///
  /// In en, this message translates to:
  /// **'{items} items · {invoices} invoices'**
  String itemsAndInvoices(Object invoices, Object items);

  /// No description provided for @employeesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Staff performance, terminal assignments & permissions'**
  String get employeesSubtitle;

  /// No description provided for @registeredAccounts.
  ///
  /// In en, this message translates to:
  /// **'{count} registered accounts'**
  String registeredAccounts(Object count);

  /// No description provided for @topPerformerSummary.
  ///
  /// In en, this message translates to:
  /// **'{amount} today · {items} items'**
  String topPerformerSummary(Object amount, Object items);

  /// No description provided for @dailySalesAverage.
  ///
  /// In en, this message translates to:
  /// **'Daily sales average'**
  String get dailySalesAverage;

  /// No description provided for @roleStaffLabel.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get roleStaffLabel;

  /// No description provided for @manageStaffTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage staff'**
  String get manageStaffTitle;

  /// No description provided for @creditLedgerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Active balances sorted by nearest due date'**
  String get creditLedgerSubtitle;

  /// No description provided for @acrossActiveAccounts.
  ///
  /// In en, this message translates to:
  /// **'Across {count} active accounts'**
  String acrossActiveAccounts(Object count);

  /// No description provided for @nextDueDateValue.
  ///
  /// In en, this message translates to:
  /// **'Next due {date}'**
  String nextDueDateValue(Object date);

  /// No description provided for @overdueAccountsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account past due} other{{count} accounts past due}}'**
  String overdueAccountsCount(num count);

  /// No description provided for @paymentsReceivedToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment received} other{{count} payments received}}'**
  String paymentsReceivedToday(num count);

  /// No description provided for @exportPdfLink.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdfLink;

  /// No description provided for @pickCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer'**
  String get pickCustomerTitle;

  /// No description provided for @repaymentToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get repaymentToday;

  /// No description provided for @repaymentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 repayment} other{{count} repayments}}'**
  String repaymentsCount(num count);

  /// No description provided for @currentBill.
  ///
  /// In en, this message translates to:
  /// **'Current bill'**
  String get currentBill;

  /// No description provided for @subtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotalLabel;

  /// No description provided for @discountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount (Rs.)'**
  String get discountLabel;

  /// No description provided for @totalBillLabel.
  ///
  /// In en, this message translates to:
  /// **'Total bill'**
  String get totalBillLabel;

  /// No description provided for @totalPayableLabel.
  ///
  /// In en, this message translates to:
  /// **'Total payable'**
  String get totalPayableLabel;

  /// No description provided for @fullPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Full payment'**
  String get fullPaymentLabel;

  /// No description provided for @backToMyShift.
  ///
  /// In en, this message translates to:
  /// **'Back to My shift'**
  String get backToMyShift;

  /// No description provided for @selectItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Select item'**
  String get selectItemTitle;

  /// No description provided for @selectItemHint.
  ///
  /// In en, this message translates to:
  /// **'Most sold & recent items · Tap to add to bill'**
  String get selectItemHint;

  /// No description provided for @holdLabel.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get holdLabel;

  /// No description provided for @saleOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Note & payment plan'**
  String get saleOptionsTitle;

  /// No description provided for @saleOptionsHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note, reminder or monthly payments'**
  String get saleOptionsHint;

  /// No description provided for @estimatedProfitAmount.
  ///
  /// In en, this message translates to:
  /// **'Est. profit {amount}'**
  String estimatedProfitAmount(Object amount);

  /// No description provided for @mostSoldLabel.
  ///
  /// In en, this message translates to:
  /// **'Most sold'**
  String get mostSoldLabel;

  /// No description provided for @saveSaleAndNew.
  ///
  /// In en, this message translates to:
  /// **'Save & new bill'**
  String get saveSaleAndNew;

  /// No description provided for @walkInCustomerLabel.
  ///
  /// In en, this message translates to:
  /// **'Walk-in customer'**
  String get walkInCustomerLabel;

  /// No description provided for @openBillLabel.
  ///
  /// In en, this message translates to:
  /// **'Open bill'**
  String get openBillLabel;

  /// No description provided for @viewDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get viewDetailsLabel;

  /// No description provided for @navPhones.
  ///
  /// In en, this message translates to:
  /// **'Phones'**
  String get navPhones;

  /// No description provided for @navInstallments.
  ///
  /// In en, this message translates to:
  /// **'Installments'**
  String get navInstallments;

  /// No description provided for @phonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Phones'**
  String get phonesTitle;

  /// No description provided for @phonesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Phones in stock and sold'**
  String get phonesSubtitle;

  /// No description provided for @addPhoneButton.
  ///
  /// In en, this message translates to:
  /// **'Add phone'**
  String get addPhoneButton;

  /// No description provided for @buyPhoneButton.
  ///
  /// In en, this message translates to:
  /// **'Buy phone'**
  String get buyPhoneButton;

  /// No description provided for @phonesKpiInStock.
  ///
  /// In en, this message translates to:
  /// **'Phones in stock'**
  String get phonesKpiInStock;

  /// No description provided for @phonesKpiStockValue.
  ///
  /// In en, this message translates to:
  /// **'Stock value'**
  String get phonesKpiStockValue;

  /// No description provided for @phonesKpiSold.
  ///
  /// In en, this message translates to:
  /// **'Sold phones'**
  String get phonesKpiSold;

  /// No description provided for @phonesKpiSaleValue.
  ///
  /// In en, this message translates to:
  /// **'Sale value'**
  String get phonesKpiSaleValue;

  /// No description provided for @phonesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, model or IMEI'**
  String get phonesSearchHint;

  /// No description provided for @phonesFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get phonesFilterAll;

  /// No description provided for @phonesFilterInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get phonesFilterInStock;

  /// No description provided for @phonesFilterSold.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get phonesFilterSold;

  /// No description provided for @showSoldPhones.
  ///
  /// In en, this message translates to:
  /// **'Show sold phones'**
  String get showSoldPhones;

  /// No description provided for @phoneInStockBadge.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get phoneInStockBadge;

  /// No description provided for @phoneSoldBadge.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get phoneSoldBadge;

  /// No description provided for @phonesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No phones yet. Add one or buy one from a customer.'**
  String get phonesEmpty;

  /// No description provided for @phonesNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No phones match your search.'**
  String get phonesNoMatches;

  /// No description provided for @addPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Add phone'**
  String get addPhoneTitle;

  /// No description provided for @editPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit phone'**
  String get editPhoneTitle;

  /// No description provided for @phoneNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone name / model'**
  String get phoneNameLabel;

  /// No description provided for @phoneNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Samsung Galaxy A12 64GB'**
  String get phoneNameHint;

  /// No description provided for @phoneImei1Label.
  ///
  /// In en, this message translates to:
  /// **'IMEI 1'**
  String get phoneImei1Label;

  /// No description provided for @phoneImei2Label.
  ///
  /// In en, this message translates to:
  /// **'IMEI 2'**
  String get phoneImei2Label;

  /// No description provided for @phoneImeiHelper.
  ///
  /// In en, this message translates to:
  /// **'At least one IMEI is required.'**
  String get phoneImeiHelper;

  /// No description provided for @phoneImeiRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter IMEI 1 or IMEI 2.'**
  String get phoneImeiRequired;

  /// No description provided for @phoneImeiDifferent.
  ///
  /// In en, this message translates to:
  /// **'IMEI 1 and IMEI 2 must be different.'**
  String get phoneImeiDifferent;

  /// No description provided for @phoneImeiDuplicate.
  ///
  /// In en, this message translates to:
  /// **'That IMEI number is already used by another phone.'**
  String get phoneImeiDuplicate;

  /// No description provided for @phoneAlreadyInStock.
  ///
  /// In en, this message translates to:
  /// **'This phone is already in stock.'**
  String get phoneAlreadyInStock;

  /// No description provided for @phoneNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the phone name or model.'**
  String get phoneNameRequired;

  /// No description provided for @phoneBuyingPriceRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the buying price.'**
  String get phoneBuyingPriceRequired;

  /// No description provided for @phoneBuyingPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter the buying price as a number.'**
  String get phoneBuyingPriceInvalid;

  /// No description provided for @phoneSellingPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter the selling price as a number.'**
  String get phoneSellingPriceInvalid;

  /// No description provided for @phoneLookupError.
  ///
  /// In en, this message translates to:
  /// **'Could not check that IMEI. Please try again.'**
  String get phoneLookupError;

  /// No description provided for @phonePreviouslyHere.
  ///
  /// In en, this message translates to:
  /// **'This phone was here before — this purchase will be added to its history.'**
  String get phonePreviouslyHere;

  /// No description provided for @phoneViewHistory.
  ///
  /// In en, this message translates to:
  /// **'View history'**
  String get phoneViewHistory;

  /// No description provided for @phoneIdentityLocked.
  ///
  /// In en, this message translates to:
  /// **'IMEIs cannot be changed for an existing phone.'**
  String get phoneIdentityLocked;

  /// No description provided for @phoneSaved.
  ///
  /// In en, this message translates to:
  /// **'Phone saved.'**
  String get phoneSaved;

  /// No description provided for @phoneBought.
  ///
  /// In en, this message translates to:
  /// **'Phone bought and added to history.'**
  String get phoneBought;

  /// No description provided for @buyPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Buy phone'**
  String get buyPhoneTitle;

  /// No description provided for @buySellerSection.
  ///
  /// In en, this message translates to:
  /// **'Seller'**
  String get buySellerSection;

  /// No description provided for @buySellerExisting.
  ///
  /// In en, this message translates to:
  /// **'Existing customer'**
  String get buySellerExisting;

  /// No description provided for @buySellerNew.
  ///
  /// In en, this message translates to:
  /// **'New seller'**
  String get buySellerNew;

  /// No description provided for @buySellerPick.
  ///
  /// In en, this message translates to:
  /// **'Choose customer'**
  String get buySellerPick;

  /// No description provided for @buySellerChange.
  ///
  /// In en, this message translates to:
  /// **'Change customer'**
  String get buySellerChange;

  /// No description provided for @buySellerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Seller name'**
  String get buySellerNameLabel;

  /// No description provided for @buySellerMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get buySellerMobileLabel;

  /// No description provided for @buySellerCnicLabel.
  ///
  /// In en, this message translates to:
  /// **'CNIC'**
  String get buySellerCnicLabel;

  /// No description provided for @buySellerNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the seller\'s name.'**
  String get buySellerNameRequired;

  /// No description provided for @buySellerContactRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the seller\'s mobile number or CNIC.'**
  String get buySellerContactRequired;

  /// No description provided for @buySellerAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'More than one customer matches this mobile number. Please choose the existing customer.'**
  String get buySellerAmbiguous;

  /// No description provided for @buySellerConflict.
  ///
  /// In en, this message translates to:
  /// **'This CNIC and mobile number belong to different customers. Please choose the existing customer.'**
  String get buySellerConflict;

  /// No description provided for @buyPhoneSection.
  ///
  /// In en, this message translates to:
  /// **'Phone details'**
  String get buyPhoneSection;

  /// No description provided for @buyPriceSection.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get buyPriceSection;

  /// No description provided for @buyPhonePaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Buying price (paid to seller)'**
  String get buyPhonePaidLabel;

  /// No description provided for @buyPhoneSellingPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get buyPhoneSellingPriceLabel;

  /// No description provided for @phoneTotalsBought.
  ///
  /// In en, this message translates to:
  /// **'Times bought'**
  String get phoneTotalsBought;

  /// No description provided for @phoneTotalsSold.
  ///
  /// In en, this message translates to:
  /// **'Times sold'**
  String get phoneTotalsSold;

  /// No description provided for @phoneTotalBought.
  ///
  /// In en, this message translates to:
  /// **'Total bought'**
  String get phoneTotalBought;

  /// No description provided for @phoneTotalSold.
  ///
  /// In en, this message translates to:
  /// **'Total sold'**
  String get phoneTotalSold;

  /// No description provided for @phoneTotalProfit.
  ///
  /// In en, this message translates to:
  /// **'Total profit'**
  String get phoneTotalProfit;

  /// No description provided for @phoneCurrentStatus.
  ///
  /// In en, this message translates to:
  /// **'Current status'**
  String get phoneCurrentStatus;

  /// No description provided for @phonePurchaseInitial.
  ///
  /// In en, this message translates to:
  /// **'Added stock'**
  String get phonePurchaseInitial;

  /// No description provided for @phonePurchaseBuyback.
  ///
  /// In en, this message translates to:
  /// **'Bought back from customer'**
  String get phonePurchaseBuyback;

  /// No description provided for @phonePurchaseOldStock.
  ///
  /// In en, this message translates to:
  /// **'Old stock'**
  String get phonePurchaseOldStock;

  /// No description provided for @phoneHistoryPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Installment plan'**
  String get phoneHistoryPlanTitle;

  /// No description provided for @phoneHistoryAdvanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Advance'**
  String get phoneHistoryAdvanceLabel;

  /// No description provided for @phoneHistoryFinancedLabel.
  ///
  /// In en, this message translates to:
  /// **'Financed'**
  String get phoneHistoryFinancedLabel;

  /// No description provided for @phoneHistoryMonthsLabel.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get phoneHistoryMonthsLabel;

  /// No description provided for @phoneHistoryPlanStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Plan status'**
  String get phoneHistoryPlanStatusLabel;

  /// No description provided for @phoneHistoryPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get phoneHistoryPaymentLabel;

  /// No description provided for @phoneHistoryShowMonths.
  ///
  /// In en, this message translates to:
  /// **'Show monthly payments'**
  String get phoneHistoryShowMonths;

  /// No description provided for @phoneHistoryHideMonths.
  ///
  /// In en, this message translates to:
  /// **'Hide monthly payments'**
  String get phoneHistoryHideMonths;

  /// No description provided for @showAllToggle.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAllToggle;

  /// No description provided for @showOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Show out of stock'**
  String get showOutOfStock;

  /// No description provided for @customerCnicRequiredForInstallment.
  ///
  /// In en, this message translates to:
  /// **'Add a CNIC to this customer to use Installment.'**
  String get customerCnicRequiredForInstallment;

  /// No description provided for @customerCnicDuplicate.
  ///
  /// In en, this message translates to:
  /// **'That CNIC number is already used by another customer.'**
  String get customerCnicDuplicate;

  /// No description provided for @customerPickerSearchCnic.
  ///
  /// In en, this message translates to:
  /// **'Search by name, phone or CNIC'**
  String get customerPickerSearchCnic;

  /// No description provided for @installmentPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'Installment plan'**
  String get installmentPanelTitle;

  /// No description provided for @installmentAdvanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Advance'**
  String get installmentAdvanceLabel;

  /// No description provided for @installmentAdvanceMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Advance paid with'**
  String get installmentAdvanceMethodLabel;

  /// No description provided for @installmentMonthsLabel.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get installmentMonthsLabel;

  /// No description provided for @installmentFirstDueLabel.
  ///
  /// In en, this message translates to:
  /// **'First payment date'**
  String get installmentFirstDueLabel;

  /// No description provided for @installmentScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly payments'**
  String get installmentScheduleTitle;

  /// No description provided for @installmentResetEqual.
  ///
  /// In en, this message translates to:
  /// **'Reset to equal split'**
  String get installmentResetEqual;

  /// No description provided for @installmentScheduleReset.
  ///
  /// In en, this message translates to:
  /// **'Schedule reset'**
  String get installmentScheduleReset;

  /// No description provided for @installmentMonthLabel.
  ///
  /// In en, this message translates to:
  /// **'Month {number}'**
  String installmentMonthLabel(int number);

  /// No description provided for @installmentDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String installmentDueLabel(String date);

  /// No description provided for @installmentEditMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Change month {number}'**
  String installmentEditMonthTitle(int number);

  /// No description provided for @installmentEditMonthAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get installmentEditMonthAmountLabel;

  /// No description provided for @installmentEditMonthSave.
  ///
  /// In en, this message translates to:
  /// **'Update month'**
  String get installmentEditMonthSave;

  /// No description provided for @installmentEditHint.
  ///
  /// In en, this message translates to:
  /// **'Other unpaid months adjust automatically so the total stays the same.'**
  String get installmentEditHint;

  /// No description provided for @installmentNeedsCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose a saved customer with a CNIC for Installment.'**
  String get installmentNeedsCustomer;

  /// No description provided for @installmentNeedCnic.
  ///
  /// In en, this message translates to:
  /// **'This customer needs a CNIC for Installment.'**
  String get installmentNeedCnic;

  /// No description provided for @installmentAddCnic.
  ///
  /// In en, this message translates to:
  /// **'Add CNIC'**
  String get installmentAddCnic;

  /// No description provided for @installmentChooseCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose customer'**
  String get installmentChooseCustomer;

  /// No description provided for @installmentMonthsRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter how many months.'**
  String get installmentMonthsRequired;

  /// No description provided for @installmentMonthsMax.
  ///
  /// In en, this message translates to:
  /// **'Please enter 120 monthly payments or fewer.'**
  String get installmentMonthsMax;

  /// No description provided for @installmentMonthsMin.
  ///
  /// In en, this message translates to:
  /// **'Please enter at least 1 monthly payment.'**
  String get installmentMonthsMin;

  /// No description provided for @installmentFirstDueRequired.
  ///
  /// In en, this message translates to:
  /// **'Please choose the first payment date.'**
  String get installmentFirstDueRequired;

  /// No description provided for @installmentAdvanceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter the advance as a number.'**
  String get installmentAdvanceInvalid;

  /// No description provided for @installmentAdvanceTooBig.
  ///
  /// In en, this message translates to:
  /// **'Advance must be less than the total.'**
  String get installmentAdvanceTooBig;

  /// No description provided for @installmentAdvanceMethodRequired.
  ///
  /// In en, this message translates to:
  /// **'Please choose how the advance was paid.'**
  String get installmentAdvanceMethodRequired;

  /// No description provided for @installmentScheduleInvalid.
  ///
  /// In en, this message translates to:
  /// **'The schedule does not add up to the remaining amount.'**
  String get installmentScheduleInvalid;

  /// No description provided for @installmentTotalLine.
  ///
  /// In en, this message translates to:
  /// **'Advance {advance} + {months} monthly payments = {total}'**
  String installmentTotalLine(String advance, int months, String total);

  /// No description provided for @installmentOnlyUnpaid.
  ///
  /// In en, this message translates to:
  /// **'This is the only unpaid month left, so its amount cannot be changed.'**
  String get installmentOnlyUnpaid;

  /// No description provided for @installmentTooHigh.
  ///
  /// In en, this message translates to:
  /// **'That amount is too high for this plan.'**
  String get installmentTooHigh;

  /// No description provided for @installmentBelowPaid.
  ///
  /// In en, this message translates to:
  /// **'That change would make another month less than what is already paid.'**
  String get installmentBelowPaid;

  /// No description provided for @installmentAmountTooSmall.
  ///
  /// In en, this message translates to:
  /// **'The amount must be more than what is already paid.'**
  String get installmentAmountTooSmall;

  /// No description provided for @installmentPaidMonthLocked.
  ///
  /// In en, this message translates to:
  /// **'Paid installments cannot be changed.'**
  String get installmentPaidMonthLocked;

  /// No description provided for @installmentAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter the amount as a number.'**
  String get installmentAmountInvalid;

  /// No description provided for @installmentAmountZero.
  ///
  /// In en, this message translates to:
  /// **'Each monthly payment must be more than 0.'**
  String get installmentAmountZero;

  /// No description provided for @installmentSetupHelp.
  ///
  /// In en, this message translates to:
  /// **'Split the rest into monthly payments. Advance is optional.'**
  String get installmentSetupHelp;

  /// No description provided for @installmentErrorCustomer.
  ///
  /// In en, this message translates to:
  /// **'Installment sales need a saved customer with a CNIC.'**
  String get installmentErrorCustomer;

  /// No description provided for @installmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Installments'**
  String get installmentsTitle;

  /// No description provided for @installmentsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Phone and item payment plans'**
  String get installmentsSubtitle;

  /// No description provided for @installmentsKpiActive.
  ///
  /// In en, this message translates to:
  /// **'Active plans'**
  String get installmentsKpiActive;

  /// No description provided for @installmentsKpiOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get installmentsKpiOutstanding;

  /// No description provided for @installmentsKpiDueWeek.
  ///
  /// In en, this message translates to:
  /// **'Due this week'**
  String get installmentsKpiDueWeek;

  /// No description provided for @installmentsKpiOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get installmentsKpiOverdue;

  /// No description provided for @installmentsOverdueCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment overdue} other{{count} payments overdue}}'**
  String installmentsOverdueCount(int count);

  /// No description provided for @installmentsFilterActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get installmentsFilterActive;

  /// No description provided for @installmentsFilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get installmentsFilterOverdue;

  /// No description provided for @installmentsFilterPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid off'**
  String get installmentsFilterPaid;

  /// No description provided for @installmentsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get installmentsFilterAll;

  /// No description provided for @installmentsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search customer, CNIC, phone or item'**
  String get installmentsSearchHint;

  /// No description provided for @installmentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No payment plans yet.'**
  String get installmentsEmpty;

  /// No description provided for @installmentsNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No payment plans match.'**
  String get installmentsNoMatches;

  /// No description provided for @installmentsColCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get installmentsColCustomer;

  /// No description provided for @installmentsColItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get installmentsColItems;

  /// No description provided for @installmentsColPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get installmentsColPlan;

  /// No description provided for @installmentsColNextDue.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get installmentsColNextDue;

  /// No description provided for @installmentsColRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get installmentsColRemaining;

  /// No description provided for @installmentsPlanDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment plan'**
  String get installmentsPlanDetailTitle;

  /// No description provided for @installmentsPlanNotFound.
  ///
  /// In en, this message translates to:
  /// **'Payment plan not found.'**
  String get installmentsPlanNotFound;

  /// No description provided for @installmentsPlanItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get installmentsPlanItemsTitle;

  /// No description provided for @installmentsPlanScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment schedule'**
  String get installmentsPlanScheduleTitle;

  /// No description provided for @installmentsPlanPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get installmentsPlanPaymentsTitle;

  /// No description provided for @installmentsPlanNoPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get installmentsPlanNoPayments;

  /// No description provided for @installmentsPlanProgress.
  ///
  /// In en, this message translates to:
  /// **'Paid {paid} of {total}'**
  String installmentsPlanProgress(String paid, String total);

  /// No description provided for @installmentsPlanRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get installmentsPlanRemaining;

  /// No description provided for @installmentsPlanAdvanceLine.
  ///
  /// In en, this message translates to:
  /// **'Advance {amount}'**
  String installmentsPlanAdvanceLine(String amount);

  /// No description provided for @installmentsPlanStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get installmentsPlanStatusActive;

  /// No description provided for @installmentsPlanStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid off'**
  String get installmentsPlanStatusPaid;

  /// No description provided for @installmentsPlanStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get installmentsPlanStatusCancelled;

  /// No description provided for @installmentsPlanPhoneLink.
  ///
  /// In en, this message translates to:
  /// **'Phone history'**
  String get installmentsPlanPhoneLink;

  /// No description provided for @installmentsPlanSaleLink.
  ///
  /// In en, this message translates to:
  /// **'View sale'**
  String get installmentsPlanSaleLink;

  /// No description provided for @installmentsCustomerLink.
  ///
  /// In en, this message translates to:
  /// **'Customer profile'**
  String get installmentsCustomerLink;

  /// No description provided for @installmentsCollect.
  ///
  /// In en, this message translates to:
  /// **'Collect'**
  String get installmentsCollect;

  /// No description provided for @installmentsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get installmentsOpen;

  /// No description provided for @installmentsRecordPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get installmentsRecordPaymentTitle;

  /// No description provided for @installmentsRecordPaymentSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded.'**
  String get installmentsRecordPaymentSaved;

  /// No description provided for @installmentsPushedDates.
  ///
  /// In en, this message translates to:
  /// **'Payment dates moved.'**
  String get installmentsPushedDates;

  /// No description provided for @installmentsDueSoon.
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get installmentsDueSoon;

  /// No description provided for @installmentsMixNote.
  ///
  /// In en, this message translates to:
  /// **'Payments go to the oldest unpaid month first, then plain udhaar.'**
  String get installmentsMixNote;

  /// No description provided for @udhaarPlainBalanceNote.
  ///
  /// In en, this message translates to:
  /// **'Monthly payment plans are shown in Installments.'**
  String get udhaarPlainBalanceNote;

  /// No description provided for @udhaarOpenInstallments.
  ///
  /// In en, this message translates to:
  /// **'Open Installments'**
  String get udhaarOpenInstallments;

  /// No description provided for @udhaarHasInstallmentsNote.
  ///
  /// In en, this message translates to:
  /// **'This customer also has a monthly payment plan. Payments go to the oldest unpaid month first.'**
  String get udhaarHasInstallmentsNote;

  /// No description provided for @offlineShowingSavedAt.
  ///
  /// In en, this message translates to:
  /// **'No internet. Showing saved items from {time}.'**
  String offlineShowingSavedAt(String time);

  /// No description provided for @offlinePendingTag.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get offlinePendingTag;

  /// No description provided for @offlinePendingSales.
  ///
  /// In en, this message translates to:
  /// **'Pending sales'**
  String get offlinePendingSales;

  /// No description provided for @offlinePendingPayments.
  ///
  /// In en, this message translates to:
  /// **'Pending payments'**
  String get offlinePendingPayments;

  /// No description provided for @offlinePendingQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get offlinePendingQueueTitle;

  /// No description provided for @offlinePendingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item waiting to sync} other{{count} items waiting to sync}}'**
  String offlinePendingCount(int count);

  /// No description provided for @offlineNeedsFixingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item needs fixing} other{{count} items need fixing}}'**
  String offlineNeedsFixingCount(int count);

  /// No description provided for @offlineSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get offlineSyncNow;

  /// No description provided for @offlineOnlineOnly.
  ///
  /// In en, this message translates to:
  /// **'This change needs internet. Please try again when connected.'**
  String get offlineOnlineOnly;

  /// No description provided for @offlineSignOutBlocked.
  ///
  /// In en, this message translates to:
  /// **'There are items waiting to sync. Connect to the internet and let them sync before signing out.'**
  String get offlineSignOutBlocked;

  /// No description provided for @offlineQueuedSale.
  ///
  /// In en, this message translates to:
  /// **'Sale saved on this device. It will sync when online.'**
  String get offlineQueuedSale;

  /// No description provided for @offlineQueuedPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment saved on this device. It will sync when online.'**
  String get offlineQueuedPayment;

  /// No description provided for @offlineRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get offlineRetry;

  /// No description provided for @offlineRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed.'**
  String get offlineRemoved;

  /// No description provided for @offlineSalePendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Sale pending sync'**
  String get offlineSalePendingTitle;

  /// No description provided for @offlinePaymentPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment pending sync'**
  String get offlinePaymentPendingTitle;

  /// No description provided for @offlineNeedsFixingHelp.
  ///
  /// In en, this message translates to:
  /// **'This item could not be saved. Fix it or remove it.'**
  String get offlineNeedsFixingHelp;

  /// No description provided for @offlineSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sync yet. It will try again.'**
  String get offlineSyncFailed;

  /// No description provided for @offlineSyncedAll.
  ///
  /// In en, this message translates to:
  /// **'All items synced.'**
  String get offlineSyncedAll;

  /// No description provided for @offlineQueuedNeedsFix.
  ///
  /// In en, this message translates to:
  /// **'Could not save: {reason}'**
  String offlineQueuedNeedsFix(String reason);

  /// No description provided for @offlineLastSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {time}'**
  String offlineLastSaved(String time);

  /// No description provided for @offlineQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting to sync.'**
  String get offlineQueueEmpty;

  /// No description provided for @offlineNoSavedData.
  ///
  /// In en, this message translates to:
  /// **'No saved data yet. Connect to the internet once to load your shop.'**
  String get offlineNoSavedData;

  /// No description provided for @errorInstallmentOnlyInstallment.
  ///
  /// In en, this message translates to:
  /// **'Installment plan details are only for Installment sales.'**
  String get errorInstallmentOnlyInstallment;

  /// No description provided for @errorCnicDuplicate.
  ///
  /// In en, this message translates to:
  /// **'That CNIC number is already used by another customer.'**
  String get errorCnicDuplicate;

  /// No description provided for @errorPhoneInStock.
  ///
  /// In en, this message translates to:
  /// **'This phone is already in stock.'**
  String get errorPhoneInStock;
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
