import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// The footer of every EMR page, as in RIS: a fixed "USA Division" label with
/// the viewer's public IP in the middle, and "Powered by" on the right.
class BottomBarRow extends StatefulWidget {
  const BottomBarRow({super.key});

  @override
  State<BottomBarRow> createState() => _BottomBarRowState();
}

class _BottomBarRowState extends State<BottomBarRow> {
  String? _ipAddress;
  bool _isFetchingIp = true;

  @override
  void initState() {
    super.initState();
    _fetchIPAddress();
  }

  Future<void> _fetchIPAddress() async {
    try {
      final ipResponse = await http.get(Uri.parse('https://api.ipify.org?format=json'));
      if (ipResponse.statusCode == 200) {
        _ipAddress = jsonDecode(ipResponse.body)['ip'];
      }
    } catch (e) {
      debugPrint('Error fetching IP: $e');
    }
    if (mounted) setState(() => _isFetchingIp = false);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width / 120),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Empty left slot keeps the region centred.
            const Expanded(child: SizedBox()),

            /// Region + IP
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'USA Division',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                    decoration: TextDecoration.none,
                  ),
                ),
                if (_isFetchingIp || _ipAddress != null) ...[
                  const SizedBox(width: 20),
                  Text(
                    _isFetchingIp ? 'Loading IP...' : _ipAddress!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ],
            ),

            /// Logo
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'images/powered_logo.png',
                        width: MediaQuery.of(context).size.width / 60,
                      ),
                      const Text(
                        'Powered by',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Colors.grey,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
