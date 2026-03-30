class NameParser {
  static final RegExp _episodeRegex = RegExp(r'(?:s(?:eason)?\s*(\d{1,2}))?[\s\-\_]*(?:e(?:p(?:isode)?)?|b(?:ölüm)?)\s*(\d{1,4})', caseSensitive: false);
  
  static final RegExp _fallbackAnimeRegex = RegExp(r'\-\s*0*(\d{1,4})\b');

  
  static Map<String, dynamic> parseVideoName(String filename) {
    
    String name = filename.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
    
    int? season;
    int? episode;
    String groupName = name;

    
    final match = _episodeRegex.firstMatch(name);
    if (match != null) {
      if (match.group(1) != null) season = int.tryParse(match.group(1)!);
      if (match.group(2) != null) episode = int.tryParse(match.group(2)!);
      
      groupName = name.substring(0, match.start).trim();
      groupName = groupName.replaceAll(RegExp(r'[\s\-\_\.\]\[]+$'), '');
    } else {
      
      final fallbackMatch = _fallbackAnimeRegex.firstMatch(name);
      if (fallbackMatch != null) {
        episode = int.tryParse(fallbackMatch.group(1)!);
        groupName = name.substring(0, fallbackMatch.start).trim();
      }
    }

    
    groupName = groupName.replaceAll(RegExp(r'^\[.*?\]\s*'), '').trim();

    if (groupName.isEmpty) groupName = "Diğer Videolar";

    return {
      'groupName': groupName,
      'season': season,
      'episode': episode,
      'cleanTitle': name,
    };
  }
}

