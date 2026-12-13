import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLanguage extends ChangeNotifier {
  static const preferenceKey = 'app_language';
  String _code;
  AppLanguage([this._code = 'sw']);
  String get code => _code;
  Future<void> select(String code) async {
    if (code == _code || !['en', 'sw'].contains(code)) return;
    _code = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(preferenceKey, code);
  }
}

extension AppTranslation on BuildContext {
  String tr(String label) =>
      Localizations.maybeLocaleOf(this)?.languageCode == 'sw'
          ? _kiswahili[label] ?? label
          : label;
}

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key});
  @override
  Widget build(BuildContext context) {
    final language = context.watch<AppLanguage?>();
    if (language == null) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.language),
      title: Text(context.tr('Language')),
      trailing: DropdownButton<String>(
        value: language.code,
        items: const [
          DropdownMenuItem(value: 'en', child: Text('English')),
          DropdownMenuItem(value: 'sw', child: Text('Kiswahili')),
        ],
        onChanged: (code) {
          if (code != null) language.select(code);
        },
      ),
    );
  }
}

const _kiswahili = <String, String>{
  'Description (optional)': 'Maelezo (si lazima)',
  'Services': 'Huduma',
  'View': 'Tazama',
  'Customers served': 'Wateja waliohudumiwa',
  'No services for this worker.': 'Hakuna huduma za mfanyakazi huyu.',
  'Previous': 'Zilizotangulia',
  'Next': 'Zinazofuata',
  'Close': 'Funga',
  'Payroll incomplete. Review in admin.':
      'Malipo hayajakamilika. Kagua kwenye mfumo wa usimamizi.',
  'Service unavailable. Go back to choose another.':
      'Huduma haipatikani. Rudi uchague nyingine.',
  'Optional add-on': 'Huduma ya ziada',
  'Day and night shifts': 'Zamu za mchana na usiku',
  "No payroll for this date.": "Hakuna malipo kwa tarehe hii.",
  "Expenses": "Matumizi",
  "Payroll": "Malipo ya wafanyakazi",
  "Settings": "Mipangilio",
  "Profile": "Wasifu",
  "All services": "Huduma zote",
  "Language": "Lugha",
  "Retry": "Jaribu tena",
  "Done": "Maliza",
  "Back": "Rudi",
  "Continue": "Endelea",
  "Cancel": "Ghairi",
  "Confirm": "Thibitisha",
  "Email": "Barua pepe",
  "Phone": "Simu",
  "Email or Phone": "Barua pepe au simu",
  "Password": "Nenosiri",
  "Enter your password": "Weka nenosiri lako",
  "LOGIN": "INGIA",
  "Create Account": "Fungua akaunti",
  "Full Name": "Jina kamili",
  "Full name": "Jina kamili",
  "Phone Number": "Namba ya simu",
  "Passwords must match": "Manenosiri lazima yafanane",
  "Confirm Password": "Thibitisha nenosiri",
  "SIGN UP": "JISAJILI",
  "Already have an account? ": "Tayari una akaunti? ",
  "Sign In": "Ingia",
  "By continuing you agree to Terms and Conditions":
      "Kwa kuendelea, unakubali masharti na vigezo",
  "Account information": "Taarifa za akaunti",
  "Not provided": "Haijatolewa",
  "Help and account": "Msaada na akaunti",
  "Contact Support": "Wasiliana nasi",
  "Get help and support": "Pata msaada",
  "Signing out…": "Inaondoka…",
  "Sign Out": "Ondoka",
  "Sign out of your account": "Ondoka kwenye akaunti yako",
  "Choose a service": "Chagua huduma",
  "Search services": "Tafuta huduma",
  "Choose a hairdresser to begin": "Chagua msusi ili kuanza",
  "Available alone or with a hairstyle":
      "Inapatikana pekee au pamoja na kusuka",
  "No services are configured for this branch.":
      "Hakuna huduma zilizowekwa kwa tawi hili.",
  "No services match your search.":
      "Hakuna huduma inayolingana na utafutaji wako.",
  "Could not load services. Check your connection and retry.":
      "Imeshindikana kupakia huduma. Angalia muunganisho wako kisha ujaribu tena.",
  "Hairdressers": "Wasusi",
  "Washers": "Waoshaji",
  "Refresh payroll": "Onyesha upya malipo",
  "Choose business date": "Chagua tarehe ya kazi",
  "Search worker": "Tafuta mfanyakazi",
  "Total payable": "Jumla ya kulipa",
  "Loading…": "Inapakia…",
  "Unavailable": "Haipatikani",
  "No workers match your search.":
      "Hakuna mfanyakazi anayelingana na utafutaji wako.",
  "Search washers": "Tafuta waoshaji",
  "Search wachambuzi": "Tafuta wachambuzi",
  "Search hairdressers": "Tafuta wasusi",
  "No workers with the matching role are available at this branch.":
      "Hakuna wafanyakazi wa jukumu hili katika tawi hili.",
  'Could not load workers.': 'Haikuwezekana kupakia orodha ya wafanyakazi.',
  "Retry workers": "Pakia wafanyakazi tena",
  "Add washing or kuchambua only if the customer wants it. Assign a worker to each selected extra.":
      "Ongeza kuosha au kuchambua ikiwa mteja anataka. Chagua mfanyakazi kwa kila huduma ya ziada.",
  "Washing (optional)": "Kuosha (si lazima)",
  "Kuchambua (optional)": "Kuchambua (si lazima)",
  "Select washer": "Chagua mwoshaji",
  "Select mchambuzi": "Chagua mchambuzi",
  "Select hairdresser": "Chagua msusi",
  "Extra services": "Huduma za ziada",
  "Customer details": "Taarifa za mteja",
  "Customer name": "Jina la mteja",
  "Enter the customer name": "Weka jina la mteja",
  "Enter a valid phone number": "Weka namba sahihi ya simu",
  "Confirm order": "Thibitisha oda",
  "Review order": "Kagua oda",
  "Order saved": "Oda imehifadhiwa",
  "Saving…": "Inahifadhi…",
  "Print receipt": "Chapisha risiti",
  "The selected service is unavailable. Go back and select a service.":
      "Huduma iliyochaguliwa haipatikani. Rudi uchague huduma.",
  "Check the customer, services and workers. The order is saved only when you tap Confirm order.":
      "Kagua taarifa za mteja, huduma na wafanyakazi. Oda itahifadhiwa ukibonyeza Thibitisha oda.",
  "Confirm Submission": "Thibitisha kutuma",
  "Amount: ": "Kiasi: ",
  "Description: ": "Maelezo: ",
  "Expense Type": "Aina ya matumizi",
  "Amount": "Kiasi",
  "Description": "Maelezo",
  "SUBMIT": "TUMA",
  "Customer": "Mteja",
  "Worker": "Mfanyakazi",
  "Receipt": "Risiti",
  "Total": "Jumla",
  "Step": "Hatua",
  "of": "kati ya",
};
