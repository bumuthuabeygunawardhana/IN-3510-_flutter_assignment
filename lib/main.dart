import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather Dashboard',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const WeatherDashboard(),
    );
  }
}

class WeatherDashboard extends StatefulWidget {
  const WeatherDashboard({super.key});

  @override
  State<WeatherDashboard> createState() => _WeatherDashboardState();
}

class _WeatherDashboardState extends State<WeatherDashboard> {
  final TextEditingController _indexController = TextEditingController(
    text: '224026M',
  );

  double? _latitude;
  double? _longitude;
  String? _requestUrl;
  String? _temperature;
  String? _windSpeed;
  String? _weatherCode;
  String? _lastUpdated;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isCached = false;

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    // Calculate coordinates for the default index on load
    _calculateCoordinates(_indexController.text);
  }

  // Calculate coordinates from student index
  void _calculateCoordinates(String index) {
    // Remove non-numeric characters except first 4 digits
    String numericPart = index.replaceAll(RegExp(r'[^0-9]'), '');

    if (numericPart.length >= 4) {
      int firstTwo = int.parse(numericPart.substring(0, 2));
      int nextTwo = int.parse(numericPart.substring(2, 4));

      setState(() {
        _latitude = 5.0 + (firstTwo / 10.0);
        _longitude = 79.0 + (nextTwo / 10.0);
        _requestUrl =
            'https://api.open-meteo.com/v1/forecast?latitude=${_latitude!.toStringAsFixed(1)}&longitude=${_longitude!.toStringAsFixed(1)}&current_weather=true';
      });
    }
  }

  // Fetch weather data from API
  Future<void> _fetchWeather() async {
    if (_indexController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your student index';
      });
      return;
    }

    _calculateCoordinates(_indexController.text);

    if (_latitude == null || _longitude == null) {
      setState(() {
        _errorMessage = 'Invalid index format';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isCached = false;
    });

    try {
      final response = await http.get(Uri.parse(_requestUrl!));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final currentWeather = data['current_weather'];

        final now = DateTime.now();
        final formattedTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(now);

        setState(() {
          _temperature = currentWeather['temperature'].toString();
          _windSpeed = currentWeather['windspeed'].toString();
          _weatherCode = currentWeather['weathercode'].toString();
          _lastUpdated = formattedTime;
          _isLoading = false;
        });

        // Cache the successful result
        await _cacheWeatherData();
      } else {
        setState(() {
          _errorMessage =
              'Failed to fetch weather data. Status: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage =
            'Error: ${e.toString()}. Showing cached data if available.';
        _isLoading = false;
      });
      // Try to load cached data on error
      await _loadCachedData();
    }
  }

  // Cache weather data locally
  Future<void> _cacheWeatherData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('temperature', _temperature ?? '');
    await prefs.setString('windSpeed', _windSpeed ?? '');
    await prefs.setString('weatherCode', _weatherCode ?? '');
    await prefs.setString('lastUpdated', _lastUpdated ?? '');
    await prefs.setString('latitude', _latitude?.toString() ?? '');
    await prefs.setString('longitude', _longitude?.toString() ?? '');
    await prefs.setString('requestUrl', _requestUrl ?? '');
    await prefs.setString('studentIndex', _indexController.text);
  }

  // Load cached weather data
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedTemp = prefs.getString('temperature');

    if (cachedTemp != null && cachedTemp.isNotEmpty) {
      setState(() {
        _temperature = cachedTemp;
        _windSpeed = prefs.getString('windSpeed');
        _weatherCode = prefs.getString('weatherCode');
        _lastUpdated = prefs.getString('lastUpdated');
        _latitude = double.tryParse(prefs.getString('latitude') ?? '');
        _longitude = double.tryParse(prefs.getString('longitude') ?? '');
        _requestUrl = prefs.getString('requestUrl');
        _indexController.text = prefs.getString('studentIndex') ?? '224026M';
        _isCached = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Personalized Weather Dashboard'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Student Index Input
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Student Index',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _indexController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Enter your student index (e.g., 224026M)',
                      ),
                      onChanged: (value) => _calculateCoordinates(value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Computed Coordinates
            if (_latitude != null && _longitude != null)
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Computed Coordinates',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Latitude: ${_latitude!.toStringAsFixed(2)}°',
                        style: const TextStyle(fontSize: 18),
                      ),
                      Text(
                        'Longitude: ${_longitude!.toStringAsFixed(2)}°',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // Fetch Weather Button
            ElevatedButton(
              onPressed: _isLoading ? null : _fetchWeather,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Fetch Weather', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(height: 16),

            // Error Message
            if (_errorMessage != null)
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Weather Data Display
            if (_temperature != null)
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Current Weather',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_isCached)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                '(cached)',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.thermostat, color: Colors.red),
                          const SizedBox(width: 8),
                          Text(
                            'Temperature: $_temperature°C',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.air, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text(
                            'Wind Speed: $_windSpeed km/h',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.cloud, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            'Weather Code: $_weatherCode',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.access_time, color: Colors.purple),
                          const SizedBox(width: 8),
                          Text(
                            'Last Updated: $_lastUpdated',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // Request URL Display
            if (_requestUrl != null)
              Card(
                color: Colors.grey.shade100,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'API Request URL:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        _requestUrl!,
                        style: const TextStyle(
                          fontSize: 10,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _indexController.dispose();
    super.dispose();
  }
}
