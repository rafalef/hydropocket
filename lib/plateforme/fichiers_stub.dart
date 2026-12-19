// Version hors navigateur (tests) : pas d'accès aux fichiers.

enum ResultatPartage { enregistre, annule, impossible }

Future<ResultatPartage> enregistrerFichier(String nom, String contenu) async => ResultatPartage.impossible;

Future<String?> choisirFichier() async => null;

Future<bool> demanderStockagePersistant() async => false;
