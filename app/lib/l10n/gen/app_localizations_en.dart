// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ShopStock';

  @override
  String get loginTitle => 'Welcome back';

  @override
  String get loginSubtitle => 'Sign in to see your shop.';

  @override
  String get usernameLabel => 'Username';

  @override
  String get passwordLabel => 'Password';

  @override
  String get rememberMe => 'Remember me';

  @override
  String get signIn => 'Sign in';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get loginMissingFields => 'Please type your username and password.';

  @override
  String get loginWrongDetails => 'That username or password is not right.';

  @override
  String get loginNoInternet => 'No internet. Please try again when connected.';

  @override
  String get loginProblem => 'Could not sign in. Please try again.';

  @override
  String get accountTurnedOff => 'This account is turned off. Ask the owner.';

  @override
  String get logout => 'Log out';

  @override
  String get navHome => 'Home';

  @override
  String get navStock => 'Stock';

  @override
  String get navSales => 'Sales';

  @override
  String get navMore => 'More';

  @override
  String get navSell => 'Sell';

  @override
  String get navMySales => 'My sales';

  @override
  String get homeEmpty => 'Today\'s numbers will appear here.';

  @override
  String get stockEmpty => 'Your stock will appear here.';

  @override
  String get salesEmpty => 'Sales will appear here.';

  @override
  String get moreTitle => 'More';

  @override
  String get versionLabel => 'Version';

  @override
  String get offlineBanner => 'No internet. Showing saved items.';

  @override
  String get ownerLabel => 'Owner';

  @override
  String get employeeLabel => 'Employee';

  @override
  String get loading => 'Loading…';

  @override
  String get somethingWentWrong => 'Something went wrong. Please try again.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String get lowStock => 'Low stock';

  @override
  String get setupTitle => 'Setup needed';

  @override
  String get setupMessage =>
      'Start the app with SUPABASE_URL and SUPABASE_ANON_KEY. See the README.';

  @override
  String get noInternetTryAgain =>
      'No internet. Please try again when connected.';

  @override
  String get errUnitMaxStock => 'A single phone can only have 1 in stock.';

  @override
  String get stockSearchHint => 'Search by name or model';

  @override
  String get filterAll => 'All';

  @override
  String get filterHidden => 'Hidden';

  @override
  String get addProduct => 'Add product';

  @override
  String get stockNoMatches => 'No products match your search.';

  @override
  String get showAsGrid => 'Show as grid';

  @override
  String get showAsList => 'Show as list';

  @override
  String get newProductTitle => 'New product';

  @override
  String get editProductTitle => 'Edit product';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get photoHint => 'Take a photo or choose one';

  @override
  String get choosePhotoTitle => 'Add a photo';

  @override
  String get photoFromCamera => 'Take a photo';

  @override
  String get photoFromGallery => 'Choose from gallery';

  @override
  String get photoFailed => 'Could not open that photo. Please try again.';

  @override
  String get nameLabel => 'Product name';

  @override
  String get categoryLabel => 'Category';

  @override
  String get sellingPriceLabel => 'Selling price';

  @override
  String get buyingPriceLabel => 'Buying price';

  @override
  String get howManyLabel => 'How many in stock';

  @override
  String get warnBelowLabel => 'Warn below';

  @override
  String get moreDetails => 'More details';

  @override
  String get brandLabel => 'Brand';

  @override
  String get compatibleModelsLabel => 'Works with models';

  @override
  String get conditionLabel => 'Condition';

  @override
  String get conditionNew => 'New';

  @override
  String get conditionUsed => 'Used';

  @override
  String get conditionRefurbished => 'Refurbished';

  @override
  String get shelfLabel => 'Shelf location';

  @override
  String get notesLabel => 'Notes';

  @override
  String get oneUsedPhone => 'This is one used phone';

  @override
  String get oneUsedPhoneHelp =>
      'Use this for one phone. Stock is fixed at 1 and you can add its IMEI.';

  @override
  String get imeiLabel => 'IMEI number (optional)';

  @override
  String get saveButton => 'Save';

  @override
  String get saving => 'Saving…';

  @override
  String get saveAndAddAnother => 'Save & add another';

  @override
  String get copyLastProduct => 'Copy last product';

  @override
  String get productSaved => 'Product saved.';

  @override
  String get productSavedPhotoFailed =>
      'Product saved, but the photo could not be uploaded. Open the product and add the photo again.';

  @override
  String get errNameRequired => 'Please enter a product name.';

  @override
  String get errCategoryRequired => 'Please choose a category.';

  @override
  String get errPriceRequired => 'Please enter the selling price.';

  @override
  String get errPriceInvalid => 'Please enter the selling price as a number.';

  @override
  String get errQtyRequired => 'Please enter how many you have.';

  @override
  String get errQtyInvalid =>
      'Please enter how many you have as a whole number.';

  @override
  String get errQtyNegative => 'How many in stock cannot be less than 0.';

  @override
  String get errNumberInvalid => 'Please enter a number.';

  @override
  String get errNumberNegative => 'This number cannot be less than 0.';

  @override
  String get productNotFound => 'Product not found.';

  @override
  String inStockCount(int count) {
    return 'In stock: $count';
  }

  @override
  String get stockHistory => 'Stock history';

  @override
  String get noHistory => 'No stock changes yet.';

  @override
  String get addStock => 'Add stock';

  @override
  String get fixStockCount => 'Fix stock count';

  @override
  String get hideProduct => 'Hide product';

  @override
  String get showProduct => 'Show product again';

  @override
  String get hiddenNotice =>
      'This product is hidden. It does not show while selling.';

  @override
  String get hideConfirmTitle => 'Hide this product?';

  @override
  String get hideConfirmBody =>
      'It will not show while selling. You can show it again later.';

  @override
  String get editButton => 'Edit';

  @override
  String get addStockHelp => 'How many are you adding?';

  @override
  String get fixStockHelp => 'How many do you have now?';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get stockUpdated => 'Stock updated.';

  @override
  String get countFixed => 'Stock count fixed.';

  @override
  String get productHidden => 'Product hidden.';

  @override
  String get productShown => 'Product is showing again.';

  @override
  String get moveInitial => 'First stock';

  @override
  String get moveRestock => 'Add stock';

  @override
  String get moveSale => 'Sold';

  @override
  String get moveSaleVoid => 'Sale cancelled';

  @override
  String get moveAdjustment => 'Stock fixed';

  @override
  String get moveDamage => 'Damaged';

  @override
  String get inStockToggle => 'In stock';

  @override
  String cartBar(int count, String total) {
    return 'Cart ($count) · $total →';
  }

  @override
  String get cartTitle => 'Cart';

  @override
  String get cartEmpty => 'Please add something to the cart first.';

  @override
  String get confirmSale => 'Confirm sale';

  @override
  String get saleSaved => 'Sale saved';

  @override
  String get saleSaving => 'Saving sale…';

  @override
  String get paymentMethodLabel => 'Payment method';

  @override
  String get customerNameLabel => 'Customer name (optional)';

  @override
  String get customerPhoneLabel => 'Customer phone (optional)';

  @override
  String get priceLabel => 'Price';

  @override
  String get removeItem => 'Remove';

  @override
  String get less => 'Less';

  @override
  String get more => 'More';

  @override
  String notEnoughStock(String name, int count) {
    return 'Not enough stock for $name ($count left).';
  }

  @override
  String notEnoughStockSimple(String name) {
    return 'Not enough stock for $name.';
  }

  @override
  String get productUnavailable => 'This product is no longer available.';

  @override
  String get paymentMethodsFailed =>
      'Could not load payment methods. Please try again.';

  @override
  String get saleDetailTitle => 'Sale';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get customerLabel => 'Customer';

  @override
  String get totalLabel => 'Total';

  @override
  String get saleNotFound => 'Sale not found.';

  @override
  String get homeSalesToday => 'Today\'s sales';

  @override
  String get homeSaleCount => 'Number of sales';

  @override
  String get homeProfit => 'Today\'s profit';

  @override
  String get homeLowStock => 'Low stock items';

  @override
  String get liveActivity => 'Live activity';

  @override
  String get noActivityYet => 'Sales will show up here as they happen.';

  @override
  String get soldBelowPrice => 'Sold below price';

  @override
  String get byPaymentTitle => 'By payment method';

  @override
  String get byEmployeeTitle => 'By employee';

  @override
  String salesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sales',
      one: '1 sale',
    );
    return '$_temp0';
  }

  @override
  String get liveLabel => 'Live';

  @override
  String get shopTimeLabel => 'Shop time (PKT)';

  @override
  String get shopFallback => 'My shop';

  @override
  String get viewStock => 'View stock →';

  @override
  String get viewAllSales => 'View all sales →';

  @override
  String acrossPaymentTypes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Across $count payment types',
      one: 'Across 1 payment type',
    );
    return '$_temp0';
  }

  @override
  String lastSaleAt(String time) {
    return 'Last sale $time';
  }

  @override
  String get noSalesYet => 'No sales yet today';

  @override
  String marginToday(String percent) {
    return '$percent% margin today';
  }

  @override
  String productsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
    );
    return '$_temp0';
  }

  @override
  String get lowShort => 'low';

  @override
  String get outShort => 'out';

  @override
  String get viewList => 'List';

  @override
  String get viewGrid => 'Grid';

  @override
  String get inStockOnly => 'In stock only';

  @override
  String get sellHint => 'Tap any product to add to cart';

  @override
  String get checkoutTitle => 'Checkout';

  @override
  String get todayLabel => 'Today';

  @override
  String get totalPaid => 'Total paid';

  @override
  String get itemsSold => 'Items sold';

  @override
  String qtyCount(int count) {
    return 'Qty $count';
  }

  @override
  String get paidAtCounter => 'Paid at counter';

  @override
  String get saleFixNotice =>
      'Need to fix a mistake? Ask the owner to cancel this sale.';

  @override
  String get toggleDarkMode => 'Switch to dark mode';

  @override
  String get toggleLightMode => 'Switch to light mode';

  @override
  String get ownerAdminLabel => 'Owner · Admin';

  @override
  String get counterLabel => 'Counter';

  @override
  String get backLabel => 'Back';

  @override
  String todaySalesWithCount(int count) {
    return 'Today\'s sales ($count)';
  }

  @override
  String lowItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String stockSummary(int total, int low, int out) {
    return '$total products · $low low stock · $out out of stock';
  }

  @override
  String allCount(int count) {
    return 'All ($count)';
  }

  @override
  String lowCount(int count) {
    return 'Low ($count)';
  }

  @override
  String outCount(int count) {
    return 'Out ($count)';
  }

  @override
  String hiddenCount(int count) {
    return 'Hidden ($count)';
  }

  @override
  String leftCount(int count) {
    return '$count left';
  }

  @override
  String get singleUnit => '1 unit';

  @override
  String warnBelowShort(int count) {
    return 'Warn below $count';
  }

  @override
  String get inStockPill => 'In stock';

  @override
  String confirmSaleWithTotal(String total) {
    return 'Confirm sale · $total';
  }

  @override
  String listPricePrefix(String price) {
    return 'List $price';
  }

  @override
  String unitPricePrefix(String price) {
    return 'Unit $price';
  }

  @override
  String todaySalesRecorded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Today · $count sales recorded',
      one: 'Today · 1 sale recorded',
    );
    return '$_temp0';
  }

  @override
  String get todayTotal => 'Today\'s total';

  @override
  String itemsSoldUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count units',
      one: '1 unit',
    );
    return '$_temp0';
  }

  @override
  String get waitingForInternet => 'Waiting for internet';

  @override
  String get backToStock => 'Back to Stock';

  @override
  String get productPhotoTitle => 'Product photo';

  @override
  String get pickImage => 'Pick image';

  @override
  String get moreDetailsOptional => 'More details (optional)';

  @override
  String get photoHelp =>
      'Take or pick a clear photo so staff can spot the product fast.';

  @override
  String get sellForEmployeeLabel => 'Sell';

  @override
  String get saleLabel => 'Sale';

  @override
  String get clearCart => 'Clear';

  @override
  String mySalesSummary(int count) {
    return 'Today · $count sales recorded';
  }

  @override
  String get saleDetailBackTitle => 'Sale';

  @override
  String get moreAccountHelp => 'Your account and app information';

  @override
  String get noSalesSelected => 'Pick a sale to see the details';

  @override
  String get statusOk => 'OK';

  @override
  String get saveStock => 'Save stock';

  @override
  String lowStockSummary(Object count) {
    return '$count low';
  }

  @override
  String outOfStockSummary(Object count) {
    return '$count out';
  }

  @override
  String currentlyInStock(String name, int count) {
    return '$name · Currently $count in stock';
  }
}
