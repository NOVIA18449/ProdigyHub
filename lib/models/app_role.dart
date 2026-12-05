enum AppRole { instructor, student, parent }

extension AppRoleLabel on AppRole {
  String get label {
    switch (this) {
      case AppRole.instructor:
        return 'Instructor';
      case AppRole.student:
        return 'Siswa';
      case AppRole.parent:
        return 'Orang Tua';
    }
  }

  String get description {
    switch (this) {
      case AppRole.instructor:
        return 'Kelola akademi dan kegiatan pembelajaran';
      case AppRole.student:
        return 'Lihat jadwal dan perkembangan belajarmu';
      case AppRole.parent:
        return 'Pantau perkembangan belajar anak';
    }
  }
}
