import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../services/profile_service.dart';

class ContactSupportScreen extends StatefulWidget {
  const ContactSupportScreen({super.key});

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _emailController = TextEditingController();
  final _messageController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _attachment;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _prefillUserEmail();
  }

  Future<void> _prefillUserEmail() async {
    try {
      final profile = await ProfileService.getProfile();
      if (mounted && profile['email'] != null && _emailController.text.isEmpty) {
        _emailController.text = profile['email'].toString();
      }
    } catch (_) {
      // ignore if user not logged in yet
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null && mounted) {
      setState(() => _attachment = File(picked.path));
    }
  }

  Future<void> _handleSendMessage() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final res = await ProfileService.submitSupportTicket(
        subject: _subjectController.text.trim(),
        email: _emailController.text.trim(),
        message: _messageController.text.trim(),
        attachment: _attachment,
      );
      final code = res['ticket']?['ticket_code'] ?? res['ticket_code'] ?? '';
      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              code.toString().isNotEmpty
                  ? 'Support ticket $code submitted!'
                  : 'Message sent to Movana Support!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Support'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Subject',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _subjectController,
                validator: (value) => Validators.required(value, 'Subject'),
                decoration: const InputDecoration(
                  hintText: 'Short title of your issue or suggestion',
                  filled: true,
                  fillColor: Color(0xFFF5F5F5),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Email Address',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _emailController,
                validator: Validators.email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'Write your email',
                  filled: true,
                  fillColor: Color(0xFFF5F5F5),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Message',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _messageController,
                validator: (value) => Validators.required(value, 'Message'),
                maxLines: 7,
                decoration: const InputDecoration(
                  hintText: 'Please explain what happened...',
                  filled: true,
                  fillColor: Color(0xFFF5F5F5),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickAttachment,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _attachment != null ? Icons.check_circle : Icons.add_photo_alternate_outlined,
                        size: 32,
                        color: _attachment != null ? Colors.green : Colors.black54,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _attachment != null
                            ? _attachment!.path.split('/').last
                            : 'Attach screenshot (optional)',
                        style: const TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              CustomButton(
                text: 'Send Message',
                onPressed: _handleSendMessage,
                isLoading: _isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
