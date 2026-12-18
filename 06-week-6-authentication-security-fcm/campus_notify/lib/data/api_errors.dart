import 'package:dio/dio.dart';

/// Memetakan [DioException] ke pesan yang ramah pengguna.
String mapDioErrorToMessage(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return 'Koneksi timeout. Periksa jaringan Anda lalu coba lagi.';
    case DioExceptionType.connectionError:
      return 'Tidak dapat terhubung ke server. Pastikan Anda sedang online.';
    case DioExceptionType.badResponse:
      final status = error.response?.statusCode;
      if (status == 401) {
        return 'Sesi Anda telah berakhir. Silakan login kembali.';
      }
      if (status == 403) {
        return 'Anda tidak memiliki izin untuk mengakses data ini.';
      }
      if (status == 404) {
        return 'Data yang diminta tidak ditemukan.';
      }
      if (status != null && status >= 500) {
        return 'Server kampus sedang mengalami gangguan. Coba beberapa saat lagi.';
      }
      return 'Permintaan gagal (kode $status).';
    case DioExceptionType.cancel:
      return 'Permintaan dibatalkan.';
    case DioExceptionType.badCertificate:
      return 'Sertifikat keamanan server tidak valid.';
    case DioExceptionType.unknown:
      return 'Terjadi kesalahan jaringan yang tidak diketahui.';
  }
}
