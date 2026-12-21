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
  String get imeiLabel => 'IMEI / phone ID';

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
  String get connectionConnected => 'Connected';

  @override
  String get connectionConnecting => 'Connecting…';

  @override
  String get connectionOffline => 'No internet';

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

  @override
  String get cancelButton => 'Cancel';

  @override
  String get closeButton => 'Close';

  @override
  String get doneButton => 'Done';

  @override
  String get callButton => 'Call';

  @override
  String get navUdhaar => 'Udhaar';

  @override
  String get udhaarOwed => 'Udhaar owed';

  @override
  String get udhaarTotalOwed => 'Total owed';

  @override
  String udhaarOwedSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers owe',
      one: '1 customer owes',
    );
    return '$_temp0';
  }

  @override
  String get udhaarSearchHint => 'Search by name or phone';

  @override
  String get udhaarEmpty => 'No one owes money right now.';

  @override
  String get udhaarNoMatches => 'No customers match your search.';

  @override
  String get udhaarCustomerPaid => 'Customer paid';

  @override
  String get udhaarAmountLabel => 'How much did they pay?';

  @override
  String udhaarRecordPayment(String amount) {
    return 'Record payment · $amount';
  }

  @override
  String get udhaarRecordPaymentPlain => 'Record payment';

  @override
  String get udhaarPaymentSaved => 'Payment recorded.';

  @override
  String get udhaarPaymentHistoryLabel => 'Customer paid';

  @override
  String get udhaarCreditSaleLabel => 'Udhaar sale';

  @override
  String get udhaarNoHistory => 'No udhaar history yet.';

  @override
  String get udhaarCallFailed => 'Could not open the phone app.';

  @override
  String get udhaarNeedsCustomer =>
      'Please choose a saved customer for udhaar.';

  @override
  String get customerNameRequiredLabel => 'Customer name';

  @override
  String get customerPhoneRequiredLabel => 'Customer phone';

  @override
  String get udhaarPhoneLabel => 'Phone';

  @override
  String get udhaarOwesLabel => 'Owes';

  @override
  String get udhaarPaidUp => 'All paid up';

  @override
  String get udhaarAmountInvalid =>
      'Please enter how much they paid as a number.';

  @override
  String get udhaarAmountTooBig =>
      'The amount cannot be more than what the customer owes.';

  @override
  String get udhaarAmountRequired => 'Please enter how much the customer paid.';

  @override
  String get udhaarHistoryTitle => 'History';

  @override
  String get udhaarPickCustomer => 'Pick a customer to see their udhaar.';

  @override
  String get udhaarCustomerNotFound => 'Customer not found.';

  @override
  String get viewUdhaar => 'View udhaar →';

  @override
  String get rangeToday => 'Today';

  @override
  String get range7Days => '7 days';

  @override
  String get range30Days => '30 days';

  @override
  String get rangeAll => 'All time';

  @override
  String get salesAllStaff => 'All staff';

  @override
  String get salesAllPayments => 'All payments';

  @override
  String get salesNoMatches => 'No sales match these filters.';

  @override
  String get salesFiltersDate => 'Date';

  @override
  String get salesFiltersStaff => 'Staff';

  @override
  String get soldByLabel => 'Sold by';

  @override
  String get profitLabel => 'Profit';

  @override
  String get saleProfitLabel => 'Profit on this sale';

  @override
  String costProfitLine(String cost, String profit) {
    return 'Buying $cost · Profit $profit';
  }

  @override
  String get cancelSaleButton => 'Cancel sale';

  @override
  String get cancelSaleTitle => 'Cancel this sale?';

  @override
  String get cancelSaleBody =>
      'Stock goes back into stock. This cannot be undone.';

  @override
  String get cancelSaleReasonLabel => 'Why are you cancelling it?';

  @override
  String get cancelSaleKeep => 'Keep sale';

  @override
  String get cancelSaleReasonRequired =>
      'Please say why this sale is cancelled.';

  @override
  String get saleCancelled => 'Sale cancelled.';

  @override
  String cancelledBecause(String reason) {
    return 'Cancelled because: $reason';
  }

  @override
  String get onUdhaarBadge => 'On udhaar';

  @override
  String get teamTitle => 'Team';

  @override
  String get teamSubtitle => 'People who can sign in and sell';

  @override
  String get addEmployee => 'Add employee';

  @override
  String get addEmployeeTitle => 'Add employee';

  @override
  String get fullNameLabel => 'Full name';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get resetPasswordTitle => 'Reset password';

  @override
  String resetPasswordBody(String name) {
    return 'Type a new password for $name.';
  }

  @override
  String get resetPasswordButton => 'Reset password';

  @override
  String get turnOffAccess => 'Turn off access';

  @override
  String get turnOnAccess => 'Turn on access';

  @override
  String get turnOffTitle => 'Turn off this account?';

  @override
  String get turnOffBody =>
      'They will not be able to sign in or sell until you turn it back on.';

  @override
  String get turnOffConfirm => 'Turn off';

  @override
  String get employeeAdded => 'Employee added.';

  @override
  String get employeeTurnedOn => 'Access turned on.';

  @override
  String get employeeTurnedOff => 'Access turned off.';

  @override
  String get passwordResetDone => 'Password changed.';

  @override
  String get employeeNotFound => 'Employee not found.';

  @override
  String get noEmployeesYet =>
      'No employees yet. Add one to let them sign in and sell.';

  @override
  String get employeeActiveBadge => 'Active';

  @override
  String get employeeTurnedOffBadge => 'Turned off';

  @override
  String get usernameHint => 'Lowercase letters and numbers, e.g. ali';

  @override
  String get errFullNameRequired => 'Please enter the employee\'s name.';

  @override
  String get errUsernameInvalid =>
      'Username must be 2–30 characters: letters, numbers, dots, dashes or underscores.';

  @override
  String get errPasswordRequired => 'Please enter a password.';

  @override
  String get errPasswordShort => 'Password must be at least 6 characters.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsShopSection => 'Shop';

  @override
  String get shopNameLabel => 'Shop name';

  @override
  String get defaultLowStockLabel => 'Default warn-below level';

  @override
  String get defaultLowStockHelp =>
      'New products start with this warn level. You can change it on each product.';

  @override
  String get settingsSaved => 'Shop details saved.';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get addCategory => 'Add category';

  @override
  String get categoryNameLabel => 'Category name';

  @override
  String get paymentMethodsTitle => 'Payment methods';

  @override
  String get addPaymentMethod => 'Add payment method';

  @override
  String get paymentMethodNameLabel => 'Payment method name';

  @override
  String get renameTitle => 'Rename';

  @override
  String get nameRequired => 'Please enter a name.';

  @override
  String get nameAlreadyUsed => 'That name is already used.';

  @override
  String get udhaarMethodFixed => 'Used for udhaar sales. Keep it on.';

  @override
  String get itemSaved => 'Saved.';

  @override
  String get errShopNameRequired => 'Please enter the shop name.';

  @override
  String get errNumberIntegerRequired => 'Please enter a whole number.';

  @override
  String get exportTitle => 'Export';

  @override
  String get exportStockCsv => 'Stock CSV';

  @override
  String get exportSalesCsv => 'Sales CSV';

  @override
  String get exportUdhaarCsv => 'Udhaar CSV';

  @override
  String get exportStockHelp =>
      'All products with buying price, selling price and stock.';

  @override
  String get exportSalesHelp => 'Sales between the two dates.';

  @override
  String get exportUdhaarHelp => 'Every customer who still owes money.';

  @override
  String get dateFromLabel => 'From';

  @override
  String get dateToLabel => 'To';

  @override
  String get exportButton => 'Export';

  @override
  String get exporting => 'Preparing…';

  @override
  String get exportFailed => 'Could not export. Please try again.';

  @override
  String get exportEmpty => 'There is nothing to export yet.';

  @override
  String get exportReady => 'Export ready.';

  @override
  String get exportDateInvalid =>
      'The second date must be the same or after the first date.';

  @override
  String get appSectionTitle => 'App';

  @override
  String get checkForUpdate => 'Check for update';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateAvailableBody(String version) {
    return 'Version $version is ready. Please update when you can.';
  }

  @override
  String get updateForceBody =>
      'This version is too old. Please update to keep using the app.';

  @override
  String get updateDownloadButton => 'Download update';

  @override
  String get updateLater => 'Later';

  @override
  String get updateUpToDate => 'You are using the latest version.';

  @override
  String get updateCheckFailed =>
      'Could not check for updates. Please try again.';

  @override
  String get updateOpenFailed => 'Could not open the download link.';

  @override
  String get moreTeamHelp => 'Add staff and manage who can sign in.';

  @override
  String get moreSettingsHelp => 'Shop name, categories, payment methods.';

  @override
  String get moreExportHelp => 'Download stock, sales and udhaar as CSV.';

  @override
  String get appInfoTitle => 'App';

  @override
  String get saleWaitingInternet => 'Sale saved. Waiting for internet.';

  @override
  String get needsFixing => 'Needs fixing';

  @override
  String get tryNow => 'Try now';

  @override
  String get removeQueuedTitle => 'Remove this sale?';

  @override
  String get removeQueuedBody =>
      'It was not saved. You can ring it up again with the correct details.';

  @override
  String get removeQueuedConfirm => 'Remove';

  @override
  String get queuedSaleRemoved => 'Sale removed.';

  @override
  String get queuedSaleErrorTitle => 'This sale could not be saved';

  @override
  String get onlineAgain => 'Online again.';

  @override
  String get checkingForUpdate => 'Checking…';

  @override
  String get deleteButton => 'Delete';

  @override
  String get deleteTitle => 'Delete this?';

  @override
  String get deleteBody => 'This cannot be undone.';

  @override
  String get errInUse =>
      'This is used by products or sales. Turn it off instead.';

  @override
  String get offLabel => 'Off';

  @override
  String get moreToolsTitle => 'Shop tools';

  @override
  String get moreAppTitle => 'App';

  @override
  String get saleCostLabel => 'Buying cost';

  @override
  String get saleTotalProfit => 'Profit';

  @override
  String get saleItemsTitle => 'Items';

  @override
  String get udhaarPaymentNoteHint => 'Note (optional)';

  @override
  String get callCustomer => 'Call customer';

  @override
  String udhaarOwesAmount(Object amount) {
    return '$amount owed';
  }

  @override
  String get saleQueueRetryHint => 'It will keep trying while the app is open.';

  @override
  String get savingLabel => 'Saving…';

  @override
  String get udhaarSubtitle => 'Customers who still owe money';

  @override
  String get settingsSubtitle => 'Shop name, categories and payment methods';

  @override
  String get exportSubtitle => 'Download your lists as CSV files';

  @override
  String get itemTurnOn => 'Turn on';

  @override
  String get itemTurnOff => 'Turn off';

  @override
  String get settingsLoadFailed =>
      'Could not load the shop details. Please try again.';

  @override
  String get teamLoadFailed => 'Could not load the team. Please try again.';

  @override
  String get categoriesLoadFailed =>
      'Could not load categories. Please try again.';

  @override
  String get paymentMethodsLoadFailed =>
      'Could not load payment methods. Please try again.';

  @override
  String get csvProduct => 'Product';

  @override
  String get csvCategory => 'Category';

  @override
  String get csvBrand => 'Brand';

  @override
  String get csvSellingPrice => 'Selling price';

  @override
  String get csvBuyingPrice => 'Buying price';

  @override
  String get csvStock => 'Stock';

  @override
  String get csvLowStockLevel => 'Warn below';

  @override
  String get csvCondition => 'Condition';

  @override
  String get csvShelf => 'Shelf';

  @override
  String get csvNotes => 'Notes';

  @override
  String get csvDate => 'Date';

  @override
  String get csvTime => 'Time';

  @override
  String get csvStaff => 'Staff';

  @override
  String get csvCustomer => 'Customer';

  @override
  String get csvPhone => 'Phone';

  @override
  String get csvPayment => 'Payment';

  @override
  String get csvQuantity => 'Quantity';

  @override
  String get csvPrice => 'Price';

  @override
  String get csvTotal => 'Total';

  @override
  String get csvStatus => 'Status';

  @override
  String get csvCancelled => 'Cancelled';

  @override
  String get csvOwed => 'Owed';

  @override
  String get updateCheckingOnLaunch => 'Checking for app updates…';

  @override
  String get openAppLabel => 'Open ShopStock';

  @override
  String get quitLabel => 'Quit';

  @override
  String get notifNewSaleTitle => 'New sale';

  @override
  String get notifLowStockTitle => 'Low stock';

  @override
  String notifSaleBody(String staff, int count, String total, String payment) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$staff sold $_temp0 · $total · $payment';
  }

  @override
  String notifLowStockBody(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count left',
      one: '1 left',
      zero: 'Out of stock',
    );
    return '$name · $_temp0';
  }

  @override
  String get startWithWindows => 'Start with Windows';

  @override
  String get startWithWindowsHelp => 'Open ShopStock when this PC turns on.';

  @override
  String get startWithWindowsFailed => 'Could not change the start-up setting.';

  @override
  String get startWithWindowsSaved => 'Start-up setting saved.';

  @override
  String get navCustomers => 'Customers';

  @override
  String get customersTitle => 'Customers';

  @override
  String get customersSubtitle =>
      'Saved customer records, balances and history';

  @override
  String get customersSearchHint =>
      'Search name, phone, CNIC, address or email';

  @override
  String get customersEmpty =>
      'No customers yet. Add one to keep their history.';

  @override
  String get customersNoMatches => 'No customers match your search.';

  @override
  String get addCustomer => 'Add customer';

  @override
  String get newCustomerTitle => 'New customer';

  @override
  String get editCustomerTitle => 'Edit customer';

  @override
  String get customerNameRequiredMessage =>
      'Please enter the customer\'s name.';

  @override
  String get customerCnicLabel => 'CNIC (optional)';

  @override
  String get customerMobileLabel => 'Mobile number (optional)';

  @override
  String get customerAddressLabel => 'Address (optional)';

  @override
  String get customerEmailLabel => 'Email (optional)';

  @override
  String get customerNotesLabel => 'Notes (optional)';

  @override
  String get customerOpeningBalanceLabel => 'Opening balance (optional)';

  @override
  String get customerSaved => 'Customer saved.';

  @override
  String get customerDeleted => 'Customer deleted.';

  @override
  String get customerDeleteTitle => 'Delete this customer?';

  @override
  String get customerDeleteBody =>
      'Only customers with no sales, payments or phones can be deleted.';

  @override
  String get customerHasHistory =>
      'This customer has history and cannot be deleted.';

  @override
  String get customerNotFound => 'Customer not found.';

  @override
  String get customerUnknown => 'Unknown customer';

  @override
  String get customerFreeText => 'Typed name';

  @override
  String get customerSavedBadge => 'Saved customer';

  @override
  String get viewCustomerProfile => 'Customer profile';

  @override
  String get customerProfileTitle => 'Customer profile';

  @override
  String get customerBalanceOwes => 'Owes';

  @override
  String get customerBalanceAdvance => 'Advance';

  @override
  String get customerPaidUp => 'All paid up';

  @override
  String get customerTotalBusiness => 'Total business';

  @override
  String get customerOpeningBalance => 'Opening balance';

  @override
  String get customerContactTitle => 'Contact details';

  @override
  String get customerSalesTitle => 'Sales';

  @override
  String get customerPaymentsTitle => 'Payments';

  @override
  String get customerPhonesTitle => 'Phones';

  @override
  String get customerPhonesBoughtTitle => 'Phones bought from this customer';

  @override
  String get customerPhonesSoldTitle => 'Phones sold to this customer';

  @override
  String get customerNoSales => 'No sales linked yet.';

  @override
  String get customerNoPayments => 'No payments yet.';

  @override
  String get customerNoPhones => 'No phones bought or sold yet.';

  @override
  String get customerPlansTitle => 'Payment plans and reminders';

  @override
  String get customerNoPlans => 'No payment plans or reminder dates yet.';

  @override
  String get saleEditCustomerButton => 'Edit customer';

  @override
  String get customerSearchOrTypeHint =>
      'Search saved customers or type a name';

  @override
  String get customerUseTypedName => 'Use this name without saving';

  @override
  String get customerTypedNameHelp =>
      'This sale will show the typed name only. It is not linked to a saved customer.';

  @override
  String get customerPickSaved => 'Choose saved customer';

  @override
  String get customerUnknownHelp => 'Leave empty to save as Unknown customer.';

  @override
  String get customerInlineAdd => 'Add new customer';

  @override
  String get customerPickerTitle => 'Choose a customer';

  @override
  String get customerPickerSearchHint => 'Search by name or phone';

  @override
  String get customerPickerOldStock => 'Old stock / seller not recorded';

  @override
  String get customerPickerNoMatches => 'No saved customers match.';

  @override
  String get customerPickerNoCustomers => 'No saved customers yet.';

  @override
  String get customerUpdateSaved => 'Sale updated.';

  @override
  String get customerUpdateTitle => 'Update sale customer';

  @override
  String get customerUpdateNameLabel => 'Customer name';

  @override
  String get customerUpdateNoSaved =>
      'No saved customer (typed name or Unknown)';

  @override
  String get customerNameOptionalHint => 'Type a name, press Enter to use it';

  @override
  String get newSaleButton => 'New sale';

  @override
  String get newSaleTitle => 'New sale';

  @override
  String get newSaleSearchHint => 'Search product by name, model or IMEI';

  @override
  String get newSaleNoMatches => 'No products match your search.';

  @override
  String get newSaleAddProduct => 'Add';

  @override
  String get newSaleStepItems => 'Add items';

  @override
  String get newSaleStepReview => 'Review sale';

  @override
  String get newSaleItemsHelp => 'Tap a product to add it to this sale';

  @override
  String get newSaleReviewHelp => 'Check the items and finish the sale';

  @override
  String newSaleReviewButton(int count) {
    return 'Review sale ($count)';
  }

  @override
  String get newSaleBackToItems => 'Back to items';

  @override
  String get selectButton => 'Select';

  @override
  String get changeButton => 'Change';

  @override
  String get paymentLabel => 'Payment';

  @override
  String get paymentChevronHelp => 'Choose how the customer paid';

  @override
  String get completeSale => 'Complete sale';

  @override
  String completeSaleWithTotal(String amount) {
    return 'Complete sale · $amount';
  }

  @override
  String saleSavedWithTotal(String total) {
    return 'Sale saved, $total';
  }

  @override
  String get tapProductToAdd => 'Tap a product to add it.';

  @override
  String get pickCustomerForCredit => 'Pick a customer to record credit';

  @override
  String get topBuyersLabel => 'Most frequent';

  @override
  String get searchCustomersHint => 'Search by name or phone';

  @override
  String addNewCustomer(String name) {
    return '+ Add \'$name\' as new customer';
  }

  @override
  String itemsForCustomer(int count, String name) {
    return '$count items for $name';
  }

  @override
  String itemsUnknownCustomer(int count) {
    return '$count items, Unknown customer';
  }

  @override
  String owesBalance(String amount) {
    return 'owes $amount';
  }

  @override
  String get saleRefLabel => 'Sale reference';

  @override
  String get okButton => 'OK';

  @override
  String get unknownCustomerLabel => 'Unknown customer';

  @override
  String get savedCustomerLabel => 'Saved customer';

  @override
  String get reminderDateLabel => 'Next reminder date (optional)';

  @override
  String get reminderNoteLabel => 'Reminder note (optional)';

  @override
  String get pickDateButton => 'Pick date';

  @override
  String get clearDateButton => 'Clear date';

  @override
  String get downPaymentLabel => 'Down payment';

  @override
  String get downPaymentMethodLabel => 'Down payment method';

  @override
  String get downPaymentAtSale => 'Down payment paid at sale';

  @override
  String get udhaarFilterAll => 'All';

  @override
  String get udhaarFilterOverdue => 'Overdue';

  @override
  String get udhaarFilterDueToday => 'Due today';

  @override
  String get udhaarFilterUpcoming => 'Due soon';

  @override
  String get udhaarFilterNoDate => 'No date';

  @override
  String get udhaarNoFilterMatches => 'No customers in this list.';

  @override
  String get udhaarDueOverdue => 'Overdue';

  @override
  String get udhaarDueToday => 'Due today';

  @override
  String udhaarDueInDays(int days) {
    return 'Due in $days days';
  }

  @override
  String get udhaarDueTomorrow => 'Due tomorrow';

  @override
  String get udhaarNextDue => 'Next due';

  @override
  String get udhaarExtendDate => 'Extend date';

  @override
  String get udhaarExtendTitle => 'Change next reminder date';

  @override
  String get udhaarExtendNewDateLabel => 'New date';

  @override
  String get udhaarExtendNoteLabel => 'Note (optional)';

  @override
  String get udhaarExtendSave => 'Save reminder';

  @override
  String get udhaarReminderSaved => 'Reminder date saved.';

  @override
  String get udhaarReminderDateMissing => 'Please choose a date.';

  @override
  String get udhaarReminderHistoryTitle => 'Reminder changes';

  @override
  String get udhaarReminderOldDate => 'Old date';

  @override
  String get udhaarReminderNewDate => 'New date';

  @override
  String get udhaarWhatsAppButton => 'WhatsApp';

  @override
  String udhaarWhatsAppMessage(String name, String amount) {
    return 'Hello $name, this is a friendly reminder about the $amount you owe. Please pay when you can. Thank you.';
  }

  @override
  String get udhaarWhatsAppFailed => 'Could not open WhatsApp.';

  @override
  String get udhaarPaymentDateLabel => 'Payment date';

  @override
  String get notifUdhaarDueTitle => 'Payment reminder';

  @override
  String notifUdhaarDueBody(String name, String amount) {
    return '$name · $amount due';
  }

  @override
  String get emiPlanTitle => 'Payment plan';

  @override
  String get emiPlansTitle => 'Payment plans';

  @override
  String get emiSetupToggle => 'Set up monthly payments';

  @override
  String get emiSetupHelp =>
      'Split the rest into monthly payments. Down payment is optional.';

  @override
  String get emiMonthsLabel => 'How many monthly payments?';

  @override
  String get emiFirstDueLabel => 'First payment date';

  @override
  String get emiSchedulePreviewTitle => 'Payment schedule';

  @override
  String get emiFinancedLabel => 'To pay in monthly payments';

  @override
  String get emiMonthlyLabel => 'Each month (about)';

  @override
  String get emiLastPaymentLabel => 'Last payment';

  @override
  String get emiTotalPriceLabel => 'Total price';

  @override
  String get emiDownPaymentMethodRequired =>
      'Please choose how the down payment was paid.';

  @override
  String get emiMonthsRequired =>
      'Please enter how many monthly payments as a whole number.';

  @override
  String get emiFirstDueRequired => 'Please choose the first payment date.';

  @override
  String get emiDownPaymentTooBig =>
      'Down payment must be less than the total.';

  @override
  String get emiDownPaymentInvalid =>
      'Please enter the down payment as a number.';

  @override
  String get emiPaid => 'Paid';

  @override
  String get emiPartlyPaid => 'Partly paid';

  @override
  String get emiUnpaid => 'Unpaid';

  @override
  String get emiOverdue => 'Overdue';

  @override
  String get emiDueToday => 'Due today';

  @override
  String get emiUpcoming => 'Upcoming';

  @override
  String get emiPaidEarly => 'Paid early';

  @override
  String get emiPaidOnTime => 'On time';

  @override
  String get emiPaidLate => 'Paid late';

  @override
  String emiPaidLateDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Paid late by $_temp0';
  }

  @override
  String emiPaidEarlyDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Paid early by $_temp0';
  }

  @override
  String get emiCancelledPlan => 'Cancelled';

  @override
  String get emiPlanPaidOff => 'Paid off';

  @override
  String get emiActivePlan => 'Active';

  @override
  String get emiPaidLabel => 'Paid';

  @override
  String get emiRemainingLabel => 'Remaining';

  @override
  String get emiDownPaymentLine => 'Down payment';

  @override
  String emiInstallmentNumber(int number) {
    return 'Payment $number';
  }

  @override
  String get emiEditTitle => 'Edit payment';

  @override
  String get emiEditDueDateLabel => 'Due date';

  @override
  String get emiEditAmountLabel => 'Amount';

  @override
  String get emiEditAmountHelp =>
      'The last unpaid payment adjusts automatically.';

  @override
  String get emiEditSave => 'Save payment';

  @override
  String get emiEditSaved => 'Payment updated.';

  @override
  String get emiEditLastHint =>
      'This is the last unpaid payment. Its amount adjusts automatically.';

  @override
  String get emiEditAmountInvalid => 'Please enter the amount as a number.';

  @override
  String get emiEditAmountTooSmall =>
      'The amount must be more than what is already paid.';

  @override
  String get emiEditDateRequired => 'Please choose a due date.';

  @override
  String get emiPushDatesButton => 'Move all unpaid dates';

  @override
  String get emiPushDatesTitle => 'Move all unpaid dates';

  @override
  String get emiPushDatesDaysLabel =>
      'Move by how many days? (use minus to move earlier)';

  @override
  String get emiPushDatesSave => 'Move dates';

  @override
  String get emiPushDatesSaved => 'Payment dates moved.';

  @override
  String get emiPushDaysRequired => 'Please enter how many days.';

  @override
  String get emiPushDaysZero => 'Please enter a number that is not zero.';

  @override
  String get emiEmptySchedule => 'No payments yet.';

  @override
  String get emiPaymentAllocHint =>
      'Payments go to the oldest unpaid payment first.';

  @override
  String get emiCancelledHelp =>
      'This payment plan was cancelled when the sale was cancelled.';

  @override
  String get emiVoidBlocked =>
      'This sale has EMI payments. Handle the refund before cancelling.';

  @override
  String get emiPaidDateLabel => 'Paid on';

  @override
  String get emiEditGood => 'Payment updated.';

  @override
  String get phoneIdLabel => 'IMEI / phone ID';

  @override
  String get phoneIdRequired => 'Please enter the IMEI or phone ID.';

  @override
  String get phoneIdInStock => 'This IMEI is already in stock.';

  @override
  String get phoneIdDuplicate =>
      'That IMEI number is already used by another phone.';

  @override
  String get buybackTitle => 'Buy this phone back';

  @override
  String get buybackHelp =>
      'This phone was in stock before. Buying it back will add it to stock again and keep its full history.';

  @override
  String get buybackButton => 'Save buy-back';

  @override
  String get buybackSellerLabel => 'Who brought this phone back?';

  @override
  String get buybackLookupError =>
      'Could not check that IMEI. Please try again.';

  @override
  String get sellerLabel => 'Bought from customer';

  @override
  String get sellerOldStock => 'Old stock / seller not recorded';

  @override
  String get sellerNotRecorded => 'Seller not recorded';

  @override
  String get phoneHistoryTitle => 'Phone history';

  @override
  String get phoneHistorySearchHint => 'Search phone by IMEI, model or brand';

  @override
  String get phoneHistoryEmpty => 'No phones match your search.';

  @override
  String get phoneHistoryNoEvents => 'No history for this phone yet.';

  @override
  String phoneHistoryBought(String seller) {
    return 'Bought from $seller';
  }

  @override
  String phoneHistoryBoughtBack(String seller) {
    return 'Bought back from $seller';
  }

  @override
  String get phoneHistoryOldStock => 'Added as old stock';

  @override
  String phoneHistorySold(String buyer) {
    return 'Sold to $buyer';
  }

  @override
  String get phoneHistoryUnknownBuyer => 'Unknown customer';

  @override
  String phoneHistoryProfit(String amount) {
    return 'Profit $amount';
  }

  @override
  String get phoneHistoryInStock => 'In stock';

  @override
  String get phoneHistorySoldOut => 'Not in stock';

  @override
  String get phoneHistoryCancelledSale => 'Cancelled sale';

  @override
  String get phoneHistoryOpenSale => 'Open sale';

  @override
  String get phoneHistoryView => 'View phone history';

  @override
  String get phoneHistoryProductLink => 'Phone history';

  @override
  String get phoneHistoryBuybackNote => 'Bought back';

  @override
  String get moreCustomersHelp => 'Customer details, balances and history.';

  @override
  String get morePhonesHelp =>
      'Search phones by IMEI and see their full history.';

  @override
  String get buybackPlusNote =>
      'Buying price was updated when this phone came back.';

  @override
  String get phoneHistoryPurchase => 'Bought';

  @override
  String get phoneHistorySale => 'Sold';

  @override
  String get buybackLookupNotPhone =>
      'This IMEI belongs to a different product, not a single phone.';

  @override
  String get saleCustomerLabel => 'Customer';

  @override
  String get phoneHistoryTitleShort => 'Phone history';

  @override
  String get customerUdhaarLink => 'Open udhaar';

  @override
  String get customerProfileEditTitle => 'Edit customer';

  @override
  String get searchLabel => 'Search';

  @override
  String get deleteButtonKeep => 'Keep';

  @override
  String get dateTodayButton => 'Today';

  @override
  String get phoneHistoryDateLabel => 'Date';

  @override
  String get emiPlanCancelledNote => 'Cancelled plan';

  @override
  String get edit => 'Edit';

  @override
  String get udhaarPaymentMethodLabel => 'Payment method';

  @override
  String get phoneHistoryBrandLabel => 'Brand';

  @override
  String get phoneHistoryNoPhone => 'Phone not found.';

  @override
  String get updateSaleButton => 'Update sale';

  @override
  String get clearCustomerButton => 'Clear customer';

  @override
  String get customerPickButton => 'Choose customer';

  @override
  String emiPaymentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments',
      one: '1 payment',
    );
    return '$_temp0';
  }

  @override
  String get customerProfilePhoneMissing => 'No phone number saved.';

  @override
  String emiPaidOnLabel(String date) {
    return 'Paid on $date';
  }

  @override
  String get phoneHistoryViewSale => 'View sale';

  @override
  String get saleCustomerPickerChange => 'Change customer';

  @override
  String get customerFormHelp =>
      'Fill in what you know. Only the name is required.';

  @override
  String customerListBalanceOwes(String amount) {
    return 'Owes $amount';
  }

  @override
  String customerListBalanceAdvance(String amount) {
    return 'Advance $amount';
  }

  @override
  String get emiStartDateHint =>
      'The first payment date is when the first monthly payment is due.';

  @override
  String get emiMonthsMax => 'Please enter 120 monthly payments or fewer.';

  @override
  String get emiPushDaysRange => 'Please enter between -3650 and 3650 days.';

  @override
  String get emiPushDaysHelp =>
      'Use a minus number to move dates earlier (for example -7).';

  @override
  String get customerContactEmpty => 'No contact details saved.';

  @override
  String get phoneHistoryNoPhonesYet => 'No used phones yet.';

  @override
  String get accountTitle => 'Account';

  @override
  String get accountSubtitle => 'Your profile, password and sign out.';

  @override
  String get accountMenu => 'Account menu';

  @override
  String get accountSettingsTitle => 'Account settings';

  @override
  String get moreAccountTileHelp => 'Change your password or sign out.';

  @override
  String get accountSecurityTitle => 'Security';

  @override
  String get changePasswordTitle => 'Change password';

  @override
  String get changePasswordHelp => 'Set a new password for signing in.';

  @override
  String get changePasswordButton => 'Change password';

  @override
  String get confirmPasswordLabel => 'Type new password again';

  @override
  String get passwordMismatch => 'Those passwords do not match.';

  @override
  String get passwordChangeFailed =>
      'Could not change your password. Please try again.';

  @override
  String get collapseSidebar => 'Minimize menu';

  @override
  String get expandSidebar => 'Expand menu';

  @override
  String get brandName => 'MobiTrack';

  @override
  String get roleAdminLabel => 'Admin';

  @override
  String get roleEmployeePosLabel => 'Employee POS';

  @override
  String get navSalesActivity => 'Sales activity';

  @override
  String get navInventory => 'Inventory';

  @override
  String get navUdhaarCredits => 'Udhar (credits)';

  @override
  String get navEmployees => 'Employees';

  @override
  String get navReports => 'Reports';

  @override
  String get reportsSubtitle => 'Financial summary and category analytics';

  @override
  String get navSettings => 'Settings';

  @override
  String get navMyShift => 'My shift';

  @override
  String get navNewSale => 'New sale';

  @override
  String get navStockLookup => 'Stock lookup';

  @override
  String get navUdharLookup => 'Udhar lookup';

  @override
  String get topSearchHint => 'Search devices, staff, sales';

  @override
  String get topSearchEmployeeHint => 'Scan IMEI or search product price...';

  @override
  String get topSearchInvoiceHint => 'Search invoice # or customer...';

  @override
  String get terminalOnline => 'POS-01 · Online';

  @override
  String get terminalConnecting => 'POS-01 · Connecting…';

  @override
  String get terminalOffline => 'POS-01 · Offline';

  @override
  String get terminalCompactOnline => 'POS-01';

  @override
  String get liveLabel => 'Live';

  @override
  String get viewAllLabel => 'View all';

  @override
  String viewAllWithCount(Object count) {
    return 'View all ($count)';
  }

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get comingSoonMessage => 'This feature is coming soon.';

  @override
  String get loadFailed => 'Could not load this data. Please try again.';

  @override
  String get todayNetProfit => 'Today\'s net profit';

  @override
  String get udharOutstanding => 'Udhar outstanding';

  @override
  String get liveSalesTitle => 'Live sales';

  @override
  String get liveSalesSubtitle => 'Latest entries from all terminals';

  @override
  String get udharDueSoon => 'Udhar due soon';

  @override
  String get noUdharDue => 'No udhar due soon.';

  @override
  String get lowStockRestock => 'Restock';

  @override
  String get employeeLeaderboard => 'Employee leaderboard';

  @override
  String get noSalesTodayShort => 'No sales yet today';

  @override
  String get colTime => 'Time';

  @override
  String get colEmployee => 'Employee';

  @override
  String get colItem => 'Item';

  @override
  String get colCost => 'Cost';

  @override
  String get colSold => 'Sold';

  @override
  String get colProfit => 'Profit';

  @override
  String get colPayment => 'Payment';

  @override
  String get colSku => 'SKU';

  @override
  String get colCategory => 'Category';

  @override
  String get colPrice => 'Price';

  @override
  String get colStock => 'Stock';

  @override
  String get colAction => 'Action';

  @override
  String get stockValuation => 'Stock valuation';

  @override
  String get phonesInStock => 'Phones in stock';

  @override
  String get outOfStockTitle => 'Out of stock';

  @override
  String get filterAllItems => 'All items';

  @override
  String get filterPhones => 'Phones';

  @override
  String get filterSpareParts => 'Spare parts';

  @override
  String get filterAccessories => 'Accessories';

  @override
  String filterLowStockCount(Object count) {
    return 'Low stock ($count)';
  }

  @override
  String get sortLowestStock => 'Lowest stock first';

  @override
  String get sortHighestValue => 'Highest value';

  @override
  String get sortRecentlyUpdated => 'Recently updated';

  @override
  String get restockLowAction => 'Restock low';

  @override
  String get addStockButton => 'Add stock';

  @override
  String get backToInventory => 'Back to inventory';

  @override
  String get addStockTitle => 'Add stock';

  @override
  String get addStockSubtitle => 'Add a new item or top up an existing one';

  @override
  String get itemDetailsTitle => 'Item details';

  @override
  String get pricingQuantityTitle => 'Pricing & quantity';

  @override
  String get saveAndAddStock => 'Save & add stock';

  @override
  String get lowStockQuickFill => 'Low stock quick-fill';

  @override
  String get recentStockReceipts => 'Recent stock receipts';

  @override
  String get noRecentReceipts => 'No recent stock receipts yet.';

  @override
  String get salesLedgerTitle => 'Sales ledger';

  @override
  String get grossSales => 'Gross sales';

  @override
  String get netProfitLabel => 'Net profit';

  @override
  String get totalOrders => 'Total orders';

  @override
  String get udharBilled => 'Udhar billed';

  @override
  String get recordPaymentButton => 'Record payment';

  @override
  String get newCreditButton => 'New credit';

  @override
  String get creditLedgerTitle => 'Credit ledger';

  @override
  String get totalOutstanding => 'Total outstanding';

  @override
  String get dueThisWeek => 'Due this week';

  @override
  String get collectedToday => 'Collected today';

  @override
  String get customerCol => 'Customer';

  @override
  String get phoneCol => 'Phone';

  @override
  String get dueDateCol => 'Due date';

  @override
  String get balanceCol => 'Balance';

  @override
  String get statusCol => 'Status';

  @override
  String get collectButton => 'Collect';

  @override
  String get remindButton => 'Remind';

  @override
  String get recentRepayments => 'Recent repayments';

  @override
  String get last7Days => 'Last 7 days';

  @override
  String get noRecentRepayments => 'No repayments in the last 7 days.';

  @override
  String daysOverdueLabel(Object days) {
    return '$days days overdue';
  }

  @override
  String dueInDaysLabel(Object days) {
    return 'Due in $days days';
  }

  @override
  String get upcomingLabel => 'Upcoming';

  @override
  String get scheduledLabel => 'Scheduled';

  @override
  String get noDueDateLabel => 'No date';

  @override
  String get dueTodayShort => 'Due today';

  @override
  String get dueTomorrowLabel => 'Due tomorrow';

  @override
  String get addStaffButton => 'Add staff';

  @override
  String get activeStaff => 'Active staff';

  @override
  String get topPerformer => 'Top performer';

  @override
  String get totalItemsSold => 'Total items sold';

  @override
  String get avgPerStaff => 'Avg. per staff';

  @override
  String get staffDirectory => 'Staff directory';

  @override
  String get colRole => 'Role';

  @override
  String get colTerminal => 'Terminal';

  @override
  String get colItemsSold => 'Items sold';

  @override
  String get colTodaysSales => 'Today\'s sales';

  @override
  String get manageButton => 'Manage';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get downloadPdf => 'Download PDF';

  @override
  String get monthlyRevenue => 'Monthly revenue';

  @override
  String get monthlyNetProfit => 'Monthly net profit';

  @override
  String get phonesVsParts => 'Phones vs parts';

  @override
  String get udharRecovery => 'Udhar recovery';

  @override
  String get sevenDaySalesProfit => '7-day sales & profit';

  @override
  String get statementDailySubtitle => 'PDF · transactions and totals';

  @override
  String get statementUdharSubtitle => 'CSV · open credit accounts';

  @override
  String get statementInventorySubtitle => 'CSV · stock valuation';

  @override
  String get savedStatements => 'Saved statements';

  @override
  String get dailyClosingPdf => 'Daily closing PDF';

  @override
  String get udharAgingCsv => 'Udhar aging summary CSV';

  @override
  String get inventoryValuationCsv => 'Inventory valuation CSV';

  @override
  String get downloadLabel => 'Download';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get shopProfile => 'Shop profile';

  @override
  String get contactPhoneLabel => 'Contact phone';

  @override
  String get storeAddressLabel => 'Store address';

  @override
  String get currencyLabel => 'Currency';

  @override
  String get invoicePrefixLabel => 'Invoice prefix';

  @override
  String get alertsAutomation => 'Alerts & automation';

  @override
  String get lowStockAlerts => 'Low stock alerts';

  @override
  String get udharDueReminders => 'Udhar due reminders';

  @override
  String get dailyClosingSummary => 'Daily closing summary';

  @override
  String get connectedTerminals => 'Connected terminals';

  @override
  String get terminalMainCounter => 'POS-01 · Main Counter';

  @override
  String get onlineLabel => 'Online';

  @override
  String terminalAssignedTo(Object name) {
    return 'Assigned to $name';
  }

  @override
  String greetingMorning(Object name) {
    return 'Good morning, $name';
  }

  @override
  String greetingAfternoon(Object name) {
    return 'Good afternoon, $name';
  }

  @override
  String greetingEvening(Object name) {
    return 'Good evening, $name';
  }

  @override
  String shiftMeta(Object role) {
    return 'Counter POS-01 · $role';
  }

  @override
  String get closeShift => 'Close shift';

  @override
  String get dailyTarget => 'Daily target';

  @override
  String get targetNotSet => 'No target set';

  @override
  String get cashInDrawer => 'Cash in drawer';

  @override
  String get quickStockCheck => 'Quick price & stock check';

  @override
  String get filterItemOrSkuHint => 'Filter item or SKU...';

  @override
  String get billButton => 'Bill';

  @override
  String get myRecentSales => 'My recent sales';

  @override
  String get noRecentSales => 'No sales yet today.';

  @override
  String get noStockMatches => 'No items match your search.';

  @override
  String get totalSalesToday => 'Total sales today';

  @override
  String get cashCollected => 'Cash collected';

  @override
  String get cardEasyPaisa => 'Card & EasyPaisa';

  @override
  String udharBilledCount(Object count) {
    return '$count credit invoices';
  }

  @override
  String get filterInvoiceItemCustomerHint =>
      'Filter invoice, item, or customer...';

  @override
  String get allPaymentsFilter => 'All';

  @override
  String get paymentCashLabel => 'Cash';

  @override
  String get paymentCardLabel => 'Card';

  @override
  String get paymentEasyPaisaLabel => 'EasyPaisa';

  @override
  String get paymentUdharLabel => 'Udhar';

  @override
  String get availableSkus => 'Available SKUs';

  @override
  String get shelfBinCol => 'Shelf/Bin';

  @override
  String get retailPriceCol => 'Retail price';

  @override
  String get unavailableButton => 'Unavailable';

  @override
  String get stockLookupTitle => 'Stock lookup';

  @override
  String get stockLookupSubtitle => 'Check retail prices and counter stock';

  @override
  String get udharLookupTitle => 'Udhar lookup';

  @override
  String get udharLookupSubtitle => 'Check credit accounts and follow up';

  @override
  String get totalStoreUdhar => 'Total store Udhar';

  @override
  String get allAccountsFilter => 'All accounts';

  @override
  String get dueSoonFilter => 'Due soon';

  @override
  String get clearedFilter => 'Cleared';

  @override
  String get lastInvoiceCol => 'Last invoice';

  @override
  String get balanceDueCol => 'Balance due';

  @override
  String get receiveButton => 'Receive';

  @override
  String get udharLookupRestricted => 'Udhar details are managed by the owner.';

  @override
  String get udharLookupRestrictedBody =>
      'Ask the owner to collect a payment or share account details.';

  @override
  String get cashierLabel => 'Cashier';

  @override
  String get liveSaleJustNow => 'Live sale · just now';

  @override
  String get dismissLabel => 'Dismiss';

  @override
  String get viewInvoiceLabel => 'View invoice';

  @override
  String itemSoldBy(Object item, Object staff) {
    return '$staff sold $item';
  }

  @override
  String get newInvoiceBadge => 'New';

  @override
  String get itemNameLabel => 'Item name';

  @override
  String get autoButton => 'Auto';

  @override
  String get quantityToAddLabel => 'Quantity to add';

  @override
  String get lowStockAlertAt => 'Low-stock alert at';

  @override
  String get costPriceLabel => 'Cost price';

  @override
  String get estimatedProfit => 'Estimated profit';

  @override
  String get totalIntakeCost => 'Total intake cost';

  @override
  String get supplierLabel => 'Supplier';

  @override
  String get invoiceRefLabel => 'Invoice / Ref';

  @override
  String get imeiBatchLabel => 'IMEI / batch';

  @override
  String get employeeShiftSubtitle => 'Today · Counter POS-01';

  @override
  String get colInvoice => 'Invoice';

  @override
  String get colItems => 'Items';

  @override
  String get colCustomer => 'Customer';

  @override
  String get colAmount => 'Amount';

  @override
  String get colDueDate => 'Due date';

  @override
  String get colBalance => 'Balance';

  @override
  String get colStatus => 'Status';

  @override
  String get colSkuShort => 'Code';

  @override
  String get colShelf => 'Shelf/Bin';

  @override
  String get colRetail => 'Retail';

  @override
  String get colValue => 'Value';

  @override
  String itemsCountShort(Object count) {
    return '$count items';
  }

  @override
  String unitsCountShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count units',
      one: '1 unit',
    );
    return '$_temp0';
  }

  @override
  String get noLowStock => 'Nothing is low on stock.';

  @override
  String get noDueThisWeek => 'Nothing due this week.';

  @override
  String get noOverdue => 'Nothing overdue.';

  @override
  String lowStockAlertCount(Object count) {
    return '$count items';
  }

  @override
  String pendingAccounts(Object count) {
    return '$count pending';
  }

  @override
  String get salesProfitChartSummary =>
      'Gross sales vs net profit for the last 7 days';

  @override
  String get netProfitShort => 'Net profit';

  @override
  String get grossShort => 'Gross';

  @override
  String get noReportData => 'No sales in this period yet.';

  @override
  String get changeTheme => 'Switch theme';

  @override
  String get accountMenuTitle => 'Account menu';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get brandDashboardTitle => 'Dashboard';

  @override
  String get inventorySubtitle =>
      'Phones, spare parts & accessories stock levels';

  @override
  String costValueAcrossSkus(Object count) {
    return 'Cost value across $count SKUs';
  }

  @override
  String modelsAvailable(Object count) {
    return '$count models available';
  }

  @override
  String get reorderRecommended => 'Reorder recommended';

  @override
  String get urgentRestockNeeded => 'Urgent restock needed';

  @override
  String activeStaffCount(Object count) {
    return '$count active staff';
  }

  @override
  String topPerformerName(Object name) {
    return '$name today';
  }

  @override
  String avgPerStaffValue(Object amount) {
    return '$amount per staff';
  }

  @override
  String get colAvgPerStaff => 'Avg / staff';

  @override
  String get colTodaySales => 'Today sales';

  @override
  String get noStaffPerformance => 'No staff sales yet today.';

  @override
  String get noTopPerformer => 'No sales yet today';

  @override
  String salesTransactionsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return '$_temp0';
  }

  @override
  String creditSalesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count credit sales today',
      one: '1 credit sale today',
    );
    return '$_temp0';
  }

  @override
  String get receivedStock => 'Stock received.';

  @override
  String get stockQuickFillSubtitle => 'Click an item to load its details';

  @override
  String get recentestReceiptsSubtitle => 'Latest stock additions';

  @override
  String get estimatedUnitProfit => 'Estimated unit profit';

  @override
  String perUnitProfitSummary(Object amount, Object percent) {
    return '+$amount per unit ($percent% margin)';
  }

  @override
  String get stockIntake => 'Add stock';

  @override
  String get backToDashboard => 'Back to Dashboard';

  @override
  String cashierNameSubtitle(Object name) {
    return 'Cashier: $name · Select phones, spare parts, or accessories to bill';
  }

  @override
  String get holdBill => 'Hold bill';

  @override
  String get clearBill => 'Clear bill';

  @override
  String get kindPhone => 'Phone';

  @override
  String get kindSparePart => 'Spare part';

  @override
  String get kindAccessory => 'Accessory';

  @override
  String salesActivitySubtitle(Object date) {
    return 'All terminal transactions · $date';
  }

  @override
  String get salesLedgerSubtitle =>
      'Filter by payment method, staff member, or item';

  @override
  String netMarginFooter(Object percent) {
    return '$percent% average margin';
  }

  @override
  String ordersCountFooter(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders',
      one: '1 order',
    );
    return '$_temp0';
  }

  @override
  String mySalesSubtitle(Object name) {
    return 'Today\'s shift invoices by $name · Counter POS-01';
  }

  @override
  String itemsAndInvoices(Object invoices, Object items) {
    return '$items items · $invoices invoices';
  }

  @override
  String get employeesSubtitle =>
      'Staff performance, terminal assignments & permissions';

  @override
  String registeredAccounts(Object count) {
    return '$count registered accounts';
  }

  @override
  String topPerformerSummary(Object amount, Object items) {
    return '$amount today · $items items';
  }

  @override
  String get dailySalesAverage => 'Daily sales average';

  @override
  String get roleStaffLabel => 'Staff';

  @override
  String get manageStaffTitle => 'Manage staff';

  @override
  String get creditLedgerSubtitle =>
      'Active balances sorted by nearest due date';

  @override
  String acrossActiveAccounts(Object count) {
    return 'Across $count active accounts';
  }

  @override
  String nextDueDateValue(Object date) {
    return 'Next due $date';
  }

  @override
  String overdueAccountsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts past due',
      one: '1 account past due',
    );
    return '$_temp0';
  }

  @override
  String paymentsReceivedToday(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments received',
      one: '1 payment received',
    );
    return '$_temp0';
  }

  @override
  String get exportPdfLink => 'Export PDF';

  @override
  String get pickCustomerTitle => 'Choose a customer';

  @override
  String get repaymentToday => 'Today';

  @override
  String repaymentsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repayments',
      one: '1 repayment',
    );
    return '$_temp0';
  }

  @override
  String get currentBill => 'Current bill';

  @override
  String get subtotalLabel => 'Subtotal';

  @override
  String get discountLabel => 'Discount (Rs.)';

  @override
  String get totalBillLabel => 'Total bill';

  @override
  String get totalPayableLabel => 'Total payable';

  @override
  String get fullPaymentLabel => 'Full payment';

  @override
  String get backToMyShift => 'Back to My shift';

  @override
  String get selectItemTitle => 'Select item';

  @override
  String get selectItemHint => 'Most sold & recent items · Tap to add to bill';

  @override
  String get holdLabel => 'Hold';

  @override
  String get saleOptionsTitle => 'Note & payment plan';

  @override
  String get saleOptionsHint => 'Add a note, reminder or monthly payments';

  @override
  String estimatedProfitAmount(Object amount) {
    return 'Est. profit $amount';
  }

  @override
  String get mostSoldLabel => 'Most sold';

  @override
  String get saveSaleAndNew => 'Save & new bill';

  @override
  String get walkInCustomerLabel => 'Walk-in customer';

  @override
  String get openBillLabel => 'Open bill';

  @override
  String get viewDetailsLabel => 'Details';

  @override
  String get navPhones => 'Phones';

  @override
  String get navInstallments => 'Installments';

  @override
  String get phonesTitle => 'Phones';

  @override
  String get phonesSubtitle => 'Phones in stock and sold';

  @override
  String get addPhoneButton => 'Add phone';

  @override
  String get buyPhoneButton => 'Buy phone';

  @override
  String get phonesKpiInStock => 'Phones in stock';

  @override
  String get phonesKpiStockValue => 'Stock value';

  @override
  String get phonesKpiSold => 'Sold phones';

  @override
  String get phonesKpiSaleValue => 'Sale value';

  @override
  String get phonesSearchHint => 'Search by name, model or IMEI';

  @override
  String get phonesFilterAll => 'All';

  @override
  String get phonesFilterInStock => 'In stock';

  @override
  String get phonesFilterSold => 'Sold';

  @override
  String get showSoldPhones => 'Show sold phones';

  @override
  String get phoneInStockBadge => 'In stock';

  @override
  String get phoneSoldBadge => 'Sold';

  @override
  String get phonesEmpty =>
      'No phones yet. Add one or buy one from a customer.';

  @override
  String get phonesNoMatches => 'No phones match your search.';

  @override
  String get addPhoneTitle => 'Add phone';

  @override
  String get editPhoneTitle => 'Edit phone';

  @override
  String get phoneNameLabel => 'Phone name / model';

  @override
  String get phoneNameHint => 'e.g. Samsung Galaxy A12 64GB';

  @override
  String get phoneImei1Label => 'IMEI 1';

  @override
  String get phoneImei2Label => 'IMEI 2';

  @override
  String get phoneImeiHelper => 'At least one IMEI is required.';

  @override
  String get phoneImeiRequired => 'Please enter IMEI 1 or IMEI 2.';

  @override
  String get phoneImeiDifferent => 'IMEI 1 and IMEI 2 must be different.';

  @override
  String get phoneImeiDuplicate =>
      'That IMEI number is already used by another phone.';

  @override
  String get phoneAlreadyInStock => 'This phone is already in stock.';

  @override
  String get phoneNameRequired => 'Please enter the phone name or model.';

  @override
  String get phoneBuyingPriceRequired => 'Please enter the buying price.';

  @override
  String get phoneBuyingPriceInvalid =>
      'Please enter the buying price as a number.';

  @override
  String get phoneSellingPriceInvalid =>
      'Please enter the selling price as a number.';

  @override
  String get phoneLookupError => 'Could not check that IMEI. Please try again.';

  @override
  String get phonePreviouslyHere =>
      'This phone was here before — this purchase will be added to its history.';

  @override
  String get phoneViewHistory => 'View history';

  @override
  String get phoneIdentityLocked =>
      'IMEIs cannot be changed for an existing phone.';

  @override
  String get phoneSaved => 'Phone saved.';

  @override
  String get phoneBought => 'Phone bought and added to history.';

  @override
  String get buyPhoneTitle => 'Buy phone';

  @override
  String get buySellerSection => 'Seller';

  @override
  String get buySellerExisting => 'Existing customer';

  @override
  String get buySellerNew => 'New seller';

  @override
  String get buySellerPick => 'Choose customer';

  @override
  String get buySellerChange => 'Change customer';

  @override
  String get buySellerNameLabel => 'Seller name';

  @override
  String get buySellerMobileLabel => 'Mobile number';

  @override
  String get buySellerCnicLabel => 'CNIC';

  @override
  String get buySellerNameRequired => 'Please enter the seller\'s name.';

  @override
  String get buySellerContactRequired =>
      'Please enter the seller\'s mobile number or CNIC.';

  @override
  String get buySellerAmbiguous =>
      'More than one customer matches this mobile number. Please choose the existing customer.';

  @override
  String get buySellerConflict =>
      'This CNIC and mobile number belong to different customers. Please choose the existing customer.';

  @override
  String get buyPhoneSection => 'Phone details';

  @override
  String get buyPriceSection => 'Price';

  @override
  String get buyPhonePaidLabel => 'Buying price (paid to seller)';

  @override
  String get buyPhoneSellingPriceLabel => 'Selling price';

  @override
  String get phoneTotalsBought => 'Times bought';

  @override
  String get phoneTotalsSold => 'Times sold';

  @override
  String get phoneTotalBought => 'Total bought';

  @override
  String get phoneTotalSold => 'Total sold';

  @override
  String get phoneTotalProfit => 'Total profit';

  @override
  String get phoneCurrentStatus => 'Current status';

  @override
  String get phonePurchaseInitial => 'Added stock';

  @override
  String get phonePurchaseBuyback => 'Bought back from customer';

  @override
  String get phonePurchaseOldStock => 'Old stock';

  @override
  String get phoneHistoryPlanTitle => 'Installment plan';

  @override
  String get phoneHistoryAdvanceLabel => 'Advance';

  @override
  String get phoneHistoryFinancedLabel => 'Financed';

  @override
  String get phoneHistoryMonthsLabel => 'Months';

  @override
  String get phoneHistoryPlanStatusLabel => 'Plan status';

  @override
  String get phoneHistoryPaymentLabel => 'Payment';

  @override
  String get phoneHistoryShowMonths => 'Show monthly payments';

  @override
  String get phoneHistoryHideMonths => 'Hide monthly payments';

  @override
  String get showAllToggle => 'Show all';

  @override
  String get showOutOfStock => 'Show out of stock';

  @override
  String get customerCnicRequiredForInstallment =>
      'Add a CNIC to this customer to use Installment.';

  @override
  String get customerCnicDuplicate =>
      'That CNIC number is already used by another customer.';

  @override
  String get customerPickerSearchCnic => 'Search by name, phone or CNIC';

  @override
  String get installmentPanelTitle => 'Installment plan';

  @override
  String get installmentAdvanceLabel => 'Advance';

  @override
  String get installmentAdvanceMethodLabel => 'Advance paid with';

  @override
  String get installmentMonthsLabel => 'Months';

  @override
  String get installmentFirstDueLabel => 'First payment date';

  @override
  String get installmentScheduleTitle => 'Monthly payments';

  @override
  String get installmentResetEqual => 'Reset to equal split';

  @override
  String get installmentScheduleReset => 'Schedule reset';

  @override
  String installmentMonthLabel(int number) {
    return 'Month $number';
  }

  @override
  String installmentDueLabel(String date) {
    return 'Due $date';
  }

  @override
  String installmentEditMonthTitle(int number) {
    return 'Change month $number';
  }

  @override
  String get installmentEditMonthAmountLabel => 'Amount';

  @override
  String get installmentEditMonthSave => 'Update month';

  @override
  String get installmentEditHint =>
      'Other unpaid months adjust automatically so the total stays the same.';

  @override
  String get installmentNeedsCustomer =>
      'Choose a saved customer with a CNIC for Installment.';

  @override
  String get installmentNeedCnic =>
      'This customer needs a CNIC for Installment.';

  @override
  String get installmentAddCnic => 'Add CNIC';

  @override
  String get installmentChooseCustomer => 'Choose customer';

  @override
  String get installmentMonthsRequired => 'Please enter how many months.';

  @override
  String get installmentMonthsMax =>
      'Please enter 120 monthly payments or fewer.';

  @override
  String get installmentMonthsMin => 'Please enter at least 1 monthly payment.';

  @override
  String get installmentFirstDueRequired =>
      'Please choose the first payment date.';

  @override
  String get installmentAdvanceInvalid =>
      'Please enter the advance as a number.';

  @override
  String get installmentAdvanceTooBig => 'Advance must be less than the total.';

  @override
  String get installmentAdvanceMethodRequired =>
      'Please choose how the advance was paid.';

  @override
  String get installmentScheduleInvalid =>
      'The schedule does not add up to the remaining amount.';

  @override
  String installmentTotalLine(String advance, int months, String total) {
    return 'Advance $advance + $months monthly payments = $total';
  }

  @override
  String get installmentOnlyUnpaid =>
      'This is the only unpaid month left, so its amount cannot be changed.';

  @override
  String get installmentTooHigh => 'That amount is too high for this plan.';

  @override
  String get installmentBelowPaid =>
      'That change would make another month less than what is already paid.';

  @override
  String get installmentAmountTooSmall =>
      'The amount must be more than what is already paid.';

  @override
  String get installmentPaidMonthLocked =>
      'Paid installments cannot be changed.';

  @override
  String get installmentAmountInvalid => 'Please enter the amount as a number.';

  @override
  String get installmentAmountZero =>
      'Each monthly payment must be more than 0.';

  @override
  String get installmentSetupHelp =>
      'Split the rest into monthly payments. Advance is optional.';

  @override
  String get installmentErrorCustomer =>
      'Installment sales need a saved customer with a CNIC.';

  @override
  String get installmentsTitle => 'Installments';

  @override
  String get installmentsSubtitle => 'Phone and item payment plans';

  @override
  String get installmentsKpiActive => 'Active plans';

  @override
  String get installmentsKpiOutstanding => 'Outstanding';

  @override
  String get installmentsKpiDueWeek => 'Due this week';

  @override
  String get installmentsKpiOverdue => 'Overdue';

  @override
  String installmentsOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments overdue',
      one: '1 payment overdue',
    );
    return '$_temp0';
  }

  @override
  String get installmentsFilterActive => 'Active';

  @override
  String get installmentsFilterOverdue => 'Overdue';

  @override
  String get installmentsFilterPaid => 'Paid off';

  @override
  String get installmentsFilterAll => 'All';

  @override
  String get installmentsSearchHint => 'Search customer, CNIC, phone or item';

  @override
  String get installmentsEmpty => 'No payment plans yet.';

  @override
  String get installmentsNoMatches => 'No payment plans match.';

  @override
  String get installmentsColCustomer => 'Customer';

  @override
  String get installmentsColItems => 'Items';

  @override
  String get installmentsColPlan => 'Plan';

  @override
  String get installmentsColNextDue => 'Next due';

  @override
  String get installmentsColRemaining => 'Remaining';

  @override
  String get installmentsPlanDetailTitle => 'Payment plan';

  @override
  String get installmentsPlanNotFound => 'Payment plan not found.';

  @override
  String get installmentsPlanItemsTitle => 'Items';

  @override
  String get installmentsPlanScheduleTitle => 'Payment schedule';

  @override
  String get installmentsPlanPaymentsTitle => 'Payments';

  @override
  String get installmentsPlanNoPayments => 'No payments yet.';

  @override
  String installmentsPlanProgress(String paid, String total) {
    return 'Paid $paid of $total';
  }

  @override
  String get installmentsPlanRemaining => 'Remaining';

  @override
  String installmentsPlanAdvanceLine(String amount) {
    return 'Advance $amount';
  }

  @override
  String get installmentsPlanStatusActive => 'Active';

  @override
  String get installmentsPlanStatusPaid => 'Paid off';

  @override
  String get installmentsPlanStatusCancelled => 'Cancelled';

  @override
  String get installmentsPlanPhoneLink => 'Phone history';

  @override
  String get installmentsPlanSaleLink => 'View sale';

  @override
  String get installmentsCustomerLink => 'Customer profile';

  @override
  String get installmentsCollect => 'Collect';

  @override
  String get installmentsOpen => 'Open';

  @override
  String get installmentsRecordPaymentTitle => 'Record payment';

  @override
  String get installmentsRecordPaymentSaved => 'Payment recorded.';

  @override
  String get installmentsPushedDates => 'Payment dates moved.';

  @override
  String get installmentsDueSoon => 'Due soon';

  @override
  String get installmentsMixNote =>
      'Payments go to the oldest unpaid month first, then plain udhaar.';

  @override
  String get udhaarPlainBalanceNote =>
      'Monthly payment plans are shown in Installments.';

  @override
  String get udhaarOpenInstallments => 'Open Installments';

  @override
  String get udhaarHasInstallmentsNote =>
      'This customer also has a monthly payment plan. Payments go to the oldest unpaid month first.';

  @override
  String offlineShowingSavedAt(String time) {
    return 'No internet. Showing saved items from $time.';
  }

  @override
  String get offlinePendingTag => 'Pending';

  @override
  String get offlinePendingSales => 'Pending sales';

  @override
  String get offlinePendingPayments => 'Pending payments';

  @override
  String get offlinePendingQueueTitle => 'Waiting to sync';

  @override
  String offlinePendingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items waiting to sync',
      one: '1 item waiting to sync',
    );
    return '$_temp0';
  }

  @override
  String offlineNeedsFixingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items need fixing',
      one: '1 item needs fixing',
    );
    return '$_temp0';
  }

  @override
  String get offlineSyncNow => 'Sync now';

  @override
  String get offlineOnlineOnly =>
      'This change needs internet. Please try again when connected.';

  @override
  String get offlineSignOutBlocked =>
      'There are items waiting to sync. Connect to the internet and let them sync before signing out.';

  @override
  String get offlineQueuedSale =>
      'Sale saved on this device. It will sync when online.';

  @override
  String get offlineQueuedPayment =>
      'Payment saved on this device. It will sync when online.';

  @override
  String get offlineRetry => 'Retry';

  @override
  String get offlineRemoved => 'Removed.';

  @override
  String get offlineSalePendingTitle => 'Sale pending sync';

  @override
  String get offlinePaymentPendingTitle => 'Payment pending sync';

  @override
  String get offlineNeedsFixingHelp =>
      'This item could not be saved. Fix it or remove it.';

  @override
  String get offlineSyncFailed => 'Could not sync yet. It will try again.';

  @override
  String get offlineSyncedAll => 'All items synced.';

  @override
  String offlineQueuedNeedsFix(String reason) {
    return 'Could not save: $reason';
  }

  @override
  String offlineLastSaved(String time) {
    return 'Saved $time';
  }

  @override
  String get offlineQueueEmpty => 'Nothing is waiting to sync.';

  @override
  String get offlineNoSavedData =>
      'No saved data yet. Connect to the internet once to load your shop.';

  @override
  String get errorInstallmentOnlyInstallment =>
      'Installment plan details are only for Installment sales.';

  @override
  String get errorCnicDuplicate =>
      'That CNIC number is already used by another customer.';

  @override
  String get errorPhoneInStock => 'This phone is already in stock.';
}
