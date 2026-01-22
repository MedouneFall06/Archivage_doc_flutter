class DocumentModel {
  final int id;
  final String titre;
  final String description;
  final String dateArchivage;
  final String fichierUrl;

  DocumentModel({
    required this.id,
    required this.titre,
    required this.description,
    required this.dateArchivage,
    required this.fichierUrl,
  });

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: int.parse(json['id'].toString()),
      titre: json['titre'],
      description: json['description'],
      dateArchivage: json['date_archivage'],
      fichierUrl: json['fichier_url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "titre": titre,
      "description": description,
      "date_archivage": dateArchivage,
      "fichier_url": fichierUrl,
    };
  }
}
