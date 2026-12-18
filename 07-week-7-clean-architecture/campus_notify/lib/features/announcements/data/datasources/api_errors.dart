import 'package:dio/dio.dart';

import '../../../../core/failures.dart';

Failure mapDioErrorToFailure(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const NetworkFailure(
        'Koneksi timeout. Periksa jaringan Anda lalu coba lagi.',
      );
    case DioExceptionType.connectionError:
      return const NetworkFailure(
        'Tidak dapat terhubung ke server. Pastikan Anda sedang online.',
      );
    case DioExceptionType.badResponse:
      final status = error.response?.statusCode;
      if (status == 401) {
        return const AuthFailure(
          'Sesi Anda telah berakhir. Silakan login kembali.',
        );
      }
      if (status == 403) {
        return const AuthFailure(
          'Anda tidak memiliki izin untuk mengakses data ini.',
        );
      }
      if (status == 404) {
        return const NetworkFailure('Data pengumuman tidak ditemukan.');
      }
      if (status != null && status >= 500) {
        return const NetworkFailure(
          'Server kampus sedang gangguan. Coba beberapa saat lagi.',
        );
      }
      return NetworkFailure('Permintaan gagal (kode $status).');
    case DioExceptionType.cancel:
      return const NetworkFailure('Permintaan dibatalkan.');
    case DioExceptionType.badCertificate:
      return const NetworkFailure('Sertifikat keamanan server tidak valid.');
    case DioExceptionType.unknown:
      return const NetworkFailure(
        'Terjadi kesalahan jaringan yang tidak diketahui.',
      );
  }
}
