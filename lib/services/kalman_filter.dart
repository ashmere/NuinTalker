/// Kalman Filter for gaze point smoothing and prediction
/// Based on the hybrid-gazing implementation
class KalmanFilter {
  // State vector: [x, y, vx, vy] (position and velocity)
  final List<double> _state;
  
  // State transition matrix (F)
  // Predicts next state based on current state
  final List<List<double>> _F;
  
  // Measurement matrix (H)
  // Maps state to measurements (we only measure position, not velocity)
  final List<List<double>> _H;
  
  // Process noise covariance (Q)
  // How much we trust the model
  final List<List<double>> _Q;
  
  // Measurement noise covariance (R)
  // How much we trust the measurements
  final List<List<double>> _R;
  
  // State covariance matrix (P)
  // Uncertainty in our state estimate
  final List<List<double>> _P;
  
  /// Creates a Kalman filter for 2D position tracking
  KalmanFilter({
    double initialX = 0.5,
    double initialY = 0.5,
    double processNoise = 0.1,
    double measurementNoise = 10.0,
  })  : _state = [initialX, initialY, 0.0, 0.0],
        _F = [
          [1.0, 0.0, 1.0, 0.0],
          [0.0, 1.0, 0.0, 1.0],
          [0.0, 0.0, 1.0, 0.0],
          [0.0, 0.0, 0.0, 1.0],
        ],
        _H = [
          [1.0, 0.0, 0.0, 0.0],
          [0.0, 1.0, 0.0, 0.0],
        ],
        _Q = [
          [processNoise, 0.0, 0.0, 0.0],
          [0.0, processNoise, 0.0, 0.0],
          [0.0, 0.0, processNoise, 0.0],
          [0.0, 0.0, 0.0, processNoise],
        ],
        _R = [
          [measurementNoise, 0.0],
          [0.0, measurementNoise],
        ],
        _P = [
          [1000.0, 0.0, 0.0, 0.0],
          [0.0, 1000.0, 0.0, 0.0],
          [0.0, 0.0, 1000.0, 0.0],
          [0.0, 0.0, 0.0, 1000.0],
        ];

  /// Get current position estimate
  List<double> get position => [_state[0], _state[1]];

  /// Predict next state (time update)
  void predict() {
    // x_predicted = F * x
    final newState = _multiplyMatrixVector(_F, _state);
    for (int i = 0; i < 4; i++) {
      _state[i] = newState[i];
    }

    // P = F * P * F^T + Q
    final FP = _multiplyMatrices(_F, _P);
    final FPF_T = _multiplyMatricesTranspose(FP, _F);
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        _P[i][j] = FPF_T[i][j] + _Q[i][j];
      }
    }
  }

  /// Update with measurement (measurement update)
  void update(double x, double y) {
    final measurement = [x, y];

    // Calculate innovation (residual): y = z - H * x
    final Hx = _multiplyMatrixVector(_H, _state);
    final innovation = [
      measurement[0] - Hx[0],
      measurement[1] - Hx[1],
    ];

    // Calculate innovation covariance: S = H * P * H^T + R
    final HP = _multiplyMatrices(_H, _P);
    final HPH_T = _multiplyMatricesTranspose(HP, _H);
    final S = [
      [HPH_T[0][0] + _R[0][0], HPH_T[0][1] + _R[0][1]],
      [HPH_T[1][0] + _R[1][0], HPH_T[1][1] + _R[1][1]],
    ];

    // Calculate Kalman gain: K = P * H^T * S^-1
    final S_inv = _invert2x2(S);
    final PH_T = _multiplyMatricesTranspose(_P, _H);
    final K = _multiplyMatrices(PH_T, S_inv);

    // Update state: x = x + K * innovation
    for (int i = 0; i < 4; i++) {
      _state[i] += K[i][0] * innovation[0] + K[i][1] * innovation[1];
    }

    // Update covariance: P = (I - K * H) * P
    final KH = _multiplyMatrices(K, _H);
    final I_KH = [
      [1.0 - KH[0][0], -KH[0][1], -KH[0][2], -KH[0][3]],
      [-KH[1][0], 1.0 - KH[1][1], -KH[1][2], -KH[1][3]],
      [-KH[2][0], -KH[2][1], 1.0 - KH[2][2], -KH[2][3]],
      [-KH[3][0], -KH[3][1], -KH[3][2], 1.0 - KH[3][3]],
    ];
    final newP = _multiplyMatrices(I_KH, _P);
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        _P[i][j] = newP[i][j];
      }
    }
  }

  // Matrix operations
  List<double> _multiplyMatrixVector(
    List<List<double>> matrix,
    List<double> vector,
  ) {
    final rows = matrix.length;
    final result = List<double>.filled(rows, 0.0);
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < vector.length; j++) {
        result[i] += matrix[i][j] * vector[j];
      }
    }
    return result;
  }

  List<List<double>> _multiplyMatrices(
    List<List<double>> A,
    List<List<double>> B,
  ) {
    final rowsA = A.length;
    final colsA = A[0].length;
    final colsB = B[0].length;
    final result = List.generate(
      rowsA,
      (_) => List<double>.filled(colsB, 0.0),
    );
    for (int i = 0; i < rowsA; i++) {
      for (int j = 0; j < colsB; j++) {
        for (int k = 0; k < colsA; k++) {
          result[i][j] += A[i][k] * B[k][j];
        }
      }
    }
    return result;
  }

  List<List<double>> _multiplyMatricesTranspose(
    List<List<double>> A,
    List<List<double>> B,
  ) {
    final rowsA = A.length;
    final rowsB = B.length;
    final result = List.generate(
      rowsA,
      (_) => List<double>.filled(rowsB, 0.0),
    );
    for (int i = 0; i < rowsA; i++) {
      for (int j = 0; j < rowsB; j++) {
        for (int k = 0; k < A[0].length; k++) {
          result[i][j] += A[i][k] * B[j][k];
        }
      }
    }
    return result;
  }

  List<List<double>> _invert2x2(List<List<double>> matrix) {
    final a = matrix[0][0];
    final b = matrix[0][1];
    final c = matrix[1][0];
    final d = matrix[1][1];
    final det = a * d - b * c;
    if (det.abs() < 1e-10) {
      // Singular matrix, return identity
      return [
        [1.0, 0.0],
        [0.0, 1.0],
      ];
    }
    final invDet = 1.0 / det;
    return [
      [d * invDet, -b * invDet],
      [-c * invDet, a * invDet],
    ];
  }
}

