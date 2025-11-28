import 'dart:convert';
import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:paquexpress_app/models/package.dart';
import 'package:paquexpress_app/services/api_service.dart';
import 'package:paquexpress_app/services/camera_service.dart';
import 'package:paquexpress_app/services/location_service.dart';

class DeliveryScreen extends StatefulWidget {
  final Package package;
  final int userId;

  const DeliveryScreen({super.key, required this.package, required this.userId});

  @override
  _DeliveryScreenState createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  final ApiService _apiService = ApiService();
  Uint8List? _imageBytes;
  Position? _currentPosition;
  bool _isLoading = false;
  bool _locationLoaded = false;
  String _locationError = '';

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      setState(() {
        _locationLoaded = false;
        _locationError = '';
      });

      Position? position = await LocationService.getCurrentLocation();
      
      if (position != null && mounted) {
        setState(() {
          _currentPosition = position;
          _locationLoaded = true;
        });
      } else {
        setState(() {
          _locationError = 'No se pudo obtener la ubicación';
          _locationLoaded = true;
        });
      }
    } catch (e) {
      print('❌ Error obteniendo ubicación: $e');
      if (mounted) {
        setState(() {
          _locationError = 'Error: $e';
          _locationLoaded = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al obtener ubicación: $e')),
        );
      }
    }
  }

  Future<void> _takePicture() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final imageBytes = await CameraService.takePicture();
      
      if (imageBytes != null && mounted) {
        setState(() {
          _imageBytes = imageBytes;
          _isLoading = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto seleccionada exitosamente')),
        );
      } else {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se seleccionó ninguna foto')),
        );
      }
    } catch (e) {
      print('❌ Error tomando foto: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al tomar foto: $e')),
        );
      }
    }
  }

  void _retakePicture() {
    setState(() {
      _imageBytes = null;
    });
  }

  Future<void> _submitDelivery() async {
    if (_imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor selecciona una foto como evidencia')),
      );
      return;
    }

    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo obtener la ubicación actual')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final base64Image = base64Encode(_imageBytes!);

      final result = await _apiService.registerDelivery(
        packageId: widget.package.id,
        agentId: widget.userId,
        photoEvidence: base64Image,
        latitude: _currentPosition!.latitude,
        longitude: _currentPosition!.longitude,
      );

      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Entrega registrada exitosamente!')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${result['message']}')),
        );
      }
    } catch (e) {
      print('❌ Error registrando entrega: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al registrar entrega: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildLocationInfo() {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: _currentPosition != null ? Colors.green[50] : Colors.grey[200],
        border: Border.all(
          color: _currentPosition != null ? Colors.green : Colors.grey,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_on, 
              size: 40, 
              color: _currentPosition != null ? Colors.green : Colors.blue,
            ),
            SizedBox(height: 10),
            if (_currentPosition != null) ...[
              Text(
                'Latitud: ${_currentPosition!.latitude.toStringAsFixed(6)}',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                'Longitud: ${_currentPosition!.longitude.toStringAsFixed(6)}',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 5),
              if (_currentPosition!.accuracy != null)
                Text(
                  'Precisión: ±${_currentPosition!.accuracy!.toStringAsFixed(2)} metros',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
            ] else if (_locationError.isNotEmpty)
              Text(
                _locationError,
                style: TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              )
            else
              Text(
                'Ubicación no disponible',
                style: TextStyle(color: Colors.grey[600]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    if (_isLoading) {
      return Container(
        height: 200,
        color: Colors.grey[200],
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 10),
              Text('Procesando imagen...'),
            ],
          ),
        ),
      );
    } else if (_imageBytes != null) {
      return Stack(
        children: [
          Image.memory(
            _imageBytes!,
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(Icons.check, color: Colors.white, size: 16),
            ),
          ),
        ],
      );
    } else {
      return Container(
        height: 200,
        color: Colors.grey[200],
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.photo_camera, size: 50, color: Colors.grey[500]),
              SizedBox(height: 10),
              Text(
                'Presiona "SELECCIONAR FOTO"',
                style: TextStyle(color: Colors.grey[600]),
              ),
              Text(
                'para elegir una imagen de tu dispositivo',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Entrega: ${widget.package.idUnico}'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Información del paquete
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.inventory_2, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          'Información del Paquete',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    _buildInfoRow('ID del Paquete', widget.package.idUnico),
                    SizedBox(height: 8),
                    _buildInfoRow('Dirección', widget.package.direccion),
                    SizedBox(height: 8),
                    _buildInfoRow('Estado', widget.package.estado),
                    SizedBox(height: 12),
                    _buildLocationInfo(),
                  ],
                ),
              ),
            ),

            SizedBox(height: 20),

            // Cámara para evidencia
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.photo_camera, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          'Evidencia Fotográfica',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Toma una foto como evidencia de la entrega:',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    SizedBox(height: 10),
                    _buildImagePreview(),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        if (_imageBytes == null)
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isLoading ? null : _takePicture,
                              icon: Icon(Icons.camera_alt),
                              label: Text(_isLoading ? 'PROCESANDO...' : 'SELECCIONAR FOTO'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _retakePicture,
                              icon: Icon(Icons.refresh),
                              label: Text('VOLVER A TOMAR'),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(vertical: 12),
                              side: BorderSide(color: Colors.blue),
                              foregroundColor: Colors.blue,
                              backgroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 20),

            // Información de ubicación
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          'Ubicación Actual',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Tu ubicación actual se registrará automáticamente:',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    SizedBox(height: 10),
                    if (!_locationLoaded)
                      Container(
                        height: 150,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 10),
                              Text('Obteniendo ubicación...'),
                            ],
                          ),
                        ),
                      )
                    else
                      _buildLocationInfo(),
                    SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _getCurrentLocation,
                      icon: Icon(Icons.refresh),
                      label: Text('ACTUALIZAR UBICACIÓN'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 30),

            // Botón de entrega
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (_isLoading || _imageBytes == null || _currentPosition == null) 
                      ? null 
                      : _submitDelivery,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _imageBytes != null && _currentPosition != null 
                        ? Colors.green 
                        : Colors.grey,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: _isLoading
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'REGISTRANDO ENTREGA...',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          'CONFIRMAR ENTREGA',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),

            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 120,
          child: Text(
            '$label:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(color: Colors.grey[800]),
          ),
        ),
      ],
    );
  }
}