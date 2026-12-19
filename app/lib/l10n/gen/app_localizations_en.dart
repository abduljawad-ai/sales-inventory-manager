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
}
