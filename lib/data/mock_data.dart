import '../models/student.dart';
import '../models/lesson.dart';
import '../models/payment.dart';

class MockData {
  static const instructors = [
    {'name': 'Ms. Clara', 'email': 'clara@prodigyhub.app', 'course': 'Piano'},
    {'name': 'Mr. Daniel', 'email': 'daniel@prodigyhub.app', 'course': 'Guitar'},
    {'name': 'Ms. Michelle', 'email': 'michelle@prodigyhub.app', 'course': 'Vocal'},
    {'name': 'Mr. Adrian', 'email': 'adrian@prodigyhub.app', 'course': 'Violin'},
    {'name': 'Mr. Kevin', 'email': 'kevin@prodigyhub.app', 'course': 'Drum'},
  ];
  static final Map<String, String> studentLevels = {
    'ST-1024': 'Beginner', 'ST-1025': 'Intermediate', 'ST-1026': 'Beginner',
    'ST-1027': 'Beginner', 'ST-1028': 'Intermediate',
  };
  static final Map<String, String> levelReasons = {};

  static const students = <Student>[
    Student(id: 'ST-1024', name: 'Nadia Putri', course: 'Piano Beginner',
        instructor: 'Ms. Clara', status: 'Aktif', progress: 82),
    Student(id: 'ST-1025', name: 'Raka Aditya', course: 'Guitar Intermediate',
        instructor: 'Mr. Daniel', status: 'Aktif', progress: 68),
    Student(id: 'ST-1026', name: 'Mika Ananda', course: 'Vocal Beginner',
        instructor: 'Ms. Michelle', status: 'Aktif', progress: 75),
    Student(id: 'ST-1027', name: 'Alya Febriani', course: 'Violin Beginner',
        instructor: 'Mr. Adrian', status: 'Aktif', progress: 42),
    Student(id: 'ST-1028', name: 'Dimas Pratama', course: 'Drum Intermediate',
        instructor: 'Mr. Kevin', status: 'Aktif', progress: 91),
  ];

  static const lessons = <Lesson>[
    Lesson(time: '09:00', title: 'Piano · Beginner', student: 'Nadia Putri',
        instructor: 'Ms. Clara', room: 'Room A', status: 'Selesai'),
    Lesson(time: '11:00', title: 'Guitar · Intermediate', student: 'Raka Aditya',
        instructor: 'Mr. Daniel', room: 'Room B', status: 'Berlangsung'),
    Lesson(time: '13:00', title: 'Vocal · Beginner', student: 'Mika Ananda',
        instructor: 'Ms. Michelle', room: 'Studio 1', status: 'Dikonfirmasi'),
    Lesson(time: '15:00', title: 'Violin · Beginner', student: 'Alya Febriani',
        instructor: 'Mr. Adrian', room: 'Room C', status: 'Akan datang'),
    Lesson(time: '16:00', title: 'Drum · Intermediate', student: 'Dimas Pratama',
        instructor: 'Mr. Kevin', room: 'Studio 2', status: 'Akan datang'),
  ];

  static const payments = <Payment>[
    Payment(invoice: 'INV-2026-0118', student: 'Alex Ananda',
        description: 'Piano Beginner · November', amount: 'Rp 450.000',
        dueDate: '25 Nov 2026', status: 'Menunggu'),
    Payment(invoice: 'INV-2026-0117', student: 'Nadia Putri',
        description: 'Piano Beginner · November', amount: 'Rp 450.000',
        dueDate: '20 Nov 2026', status: 'Lunas'),
    Payment(invoice: 'INV-2026-0116', student: 'Raka Aditya',
        description: 'Guitar Intermediate · November', amount: 'Rp 550.000',
        dueDate: '18 Nov 2026', status: 'Terlambat'),
    Payment(invoice: 'INV-2026-0115', student: 'Mika Ananda',
        description: 'Vocal Beginner · November', amount: 'Rp 500.000',
        dueDate: '25 Nov 2026', status: 'Menunggu'),
    Payment(invoice: 'INV-2026-0114', student: 'Alya Febriani',
        description: 'Violin Beginner · November', amount: 'Rp 600.000',
        dueDate: '24 Nov 2026', status: 'Terlambat'),
    Payment(invoice: 'INV-2026-0113', student: 'Dimas Pratama',
        description: 'Drum Intermediate · November', amount: 'Rp 550.000',
        dueDate: '26 Nov 2026', status: 'Menunggu'),
  ];

  static const courses = [
    {'name': 'Piano', 'level': 'Beginner – Advanced', 'duration': '50 menit', 'price': 'Rp 450.000'},
    {'name': 'Guitar', 'level': 'Beginner – Intermediate', 'duration': '50 menit', 'price': 'Rp 550.000'},
    {'name': 'Vocal', 'level': 'Beginner – Advanced', 'duration': '45 menit', 'price': 'Rp 500.000'},
    {'name': 'Violin', 'level': 'Beginner – Intermediate', 'duration': '50 menit', 'price': 'Rp 600.000'},
    {'name': 'Drum', 'level': 'Beginner – Advanced', 'duration': '50 menit', 'price': 'Rp 550.000'},
  ];

  static const materials = [
    {'title': 'Piano Practice — Lesson 04', 'type': 'PDF', 'date': '18 Nov 2026'},
    {'title': 'Basic Chord Progression', 'type': 'Video', 'date': '16 Nov 2026'},
    {'title': 'Rhythm Exercise Sheet', 'type': 'PDF', 'date': '14 Nov 2026'},
  ];

  static const evaluations = [
    {'title': 'Rhythm & Tempo', 'teacher': 'Ms. Clara', 'date': '12 Nov 2026', 'result': 'Good'},
    {'title': 'Hand Coordination', 'teacher': 'Ms. Clara', 'date': '05 Nov 2026', 'result': 'Very Good'},
    {'title': 'Basic Music Theory', 'teacher': 'Mr. Daniel', 'date': '29 Oct 2026', 'result': 'Good'},
    {'title': 'Vocal Control & Breathing', 'teacher': 'Ms. Michelle', 'date': '15 Nov 2026', 'result': 'Very Good'},
    {'title': 'Bowing Technique', 'teacher': 'Mr. Adrian', 'date': '14 Nov 2026', 'result': 'Good'},
    {'title': 'Basic Rudiments', 'teacher': 'Mr. Kevin', 'date': '13 Nov 2026', 'result': 'Good'},
  ];

  static const notifications = [
    {'title': 'Jadwal kelas mendatang', 'detail': 'Piano Class hari ini pukul 15:00.', 'time': '10 menit lalu'},
    {'title': 'Tagihan kursus', 'detail': 'Tagihan November sebesar Rp 450.000 belum dibayar.', 'time': '1 jam lalu'},
    {'title': 'Materi baru', 'detail': 'Piano Practice — Lesson 04 telah tersedia.', 'time': 'Kemarin'},
  ];
}
