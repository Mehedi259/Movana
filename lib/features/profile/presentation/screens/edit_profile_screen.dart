import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/movana_helpers.dart';
import '../../services/profile_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dobController = TextEditingController();
  final _locationController = TextEditingController();

  static const List<Map<String, String>> _countryCodes = [
    {'flag': '🇪🇨', 'code': '+593', 'name': 'Ecuador'},
    {'flag': '🇨🇴', 'code': '+57', 'name': 'Colombia'},
    {'flag': '🇵🇪', 'code': '+51', 'name': 'Peru'},
    {'flag': '🇺🇸', 'code': '+1', 'name': 'USA'},
    {'flag': '🇪🇸', 'code': '+34', 'name': 'Spain'},
  ];

  String _selectedCountryCode = '+593';
  String _selectedGender = 'Female';
  bool _isLoading = true;
  bool _isSaving = false;
  File? _imageFile;
  String? _imageUrl;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dobController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _fetchProfile() async {
    try {
      final data = await ProfileService.getProfile();
      if (!mounted) return;
      setState(() {
        final fullName = (data['full_name'] ?? data['name'] ?? '').toString().trim();
        final parts = fullName.isEmpty ? <String>[] : fullName.split(RegExp(r'\s+'));
        _firstNameController.text = parts.isNotEmpty ? parts.first : '';
        _lastNameController.text = parts.length > 1 ? parts.sublist(1).join(' ') : '';
        _emailController.text = data['email']?.toString() ?? '';

        var rawPhone = (data['phone'] ?? '').toString().trim();
        for (final cc in _countryCodes) {
          final prefix = cc['code']!;
          if (rawPhone.startsWith(prefix)) {
            _selectedCountryCode = prefix;
            rawPhone = rawPhone.substring(prefix.length).trim();
            break;
          }
        }
        _phoneController.text = rawPhone;

        _imageUrl = ApiConstants.resolveMediaUrl(
          (data['profile_picture'] ?? data['image'])?.toString(),
        );

        // Backend stores YYYY-MM-DD -> display DD/MM/YYYY
        final dobRaw = data['date_of_birth']?.toString() ?? '';
        if (dobRaw.isNotEmpty) {
          final p = dobRaw.split('-');
          _dobController.text = p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : dobRaw;
        }

        final g = data['gender']?.toString().trim() ?? '';
        if (g.isNotEmpty) {
          _selectedGender = ['Female', 'Male', 'Prefer not to say'].contains(g)
              ? g
              : (g.toLowerCase().contains('prefer') || g.toLowerCase() == 'other'
                  ? 'Prefer not to say'
                  : 'Female');
        }
        final loc = data['location']?.toString().trim() ?? '';
        _locationController.text = loc;

        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _imageFile = File(image.path));
    }
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);
    try {
      final fullName = '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}'.trim();

      String? dobStr;
      final dobText = _dobController.text.trim();
      if (dobText.isNotEmpty) {
        final parts = dobText.split('/');
        if (parts.length == 3) {
          dobStr = '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
        } else {
          dobStr = dobText;
        }
      }

      final phoneTrim = _phoneController.text.trim();
      final combinedPhone = phoneTrim.isEmpty
          ? ''
          : (phoneTrim.startsWith('+') ? phoneTrim : '$_selectedCountryCode $phoneTrim');

      await ProfileService.updateProfile({
        'name': fullName,
        'full_name': fullName,
        'phone': combinedPhone,
        'date_of_birth': ?dobStr,
        'gender': _selectedGender,
        'location': _locationController.text.trim(),
      }, imageFile: _imageFile);

      if (mounted) {
        setState(() => _isSaving = false);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil actualizado correctamente')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(MovanaHelpers.formatError(e))),
        );
      }
    }
  }

  Future<void> _showVerifiedEmailChangeDialog() async {
    final newEmailCtrl = TextEditingController();
    final otpCtrl = TextEditingController();
    bool otpSent = false;
    bool busy = false;
    String? err;

    await showDialog<void>(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setDlg) => AlertDialog(
          backgroundColor: AppColors.background,
          title: const Text(
            'Cambiar correo verificado',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                otpSent
                    ? 'Ingresa el código de verificación de 6 dígitos enviado a ${newEmailCtrl.text.trim()}.'
                    : 'Ingresa tu nuevo correo electrónico. Te enviaremos un código de 6 dígitos para confirmarlo.',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newEmailCtrl,
                enabled: !otpSent && !busy,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Nuevo correo',
                  hintText: 'maria.mora@movana.ec',
                ),
              ),
              if (otpSent) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: otpCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'Código de verificación (6 dígitos)',
                    counterText: '',
                  ),
                ),
              ],
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(fontSize: 12, color: AppColors.error)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dCtx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!otpSent) {
                        final email = newEmailCtrl.text.trim();
                        if (email.isEmpty || !email.contains('@')) {
                          setDlg(() => err = 'Ingresa un correo electrónico válido.');
                          return;
                        }
                        setDlg(() {
                          busy = true;
                          err = null;
                        });
                        try {
                          await ProfileService.requestEmailChange(email);
                          setDlg(() {
                            busy = false;
                            otpSent = true;
                          });
                        } catch (e) {
                          setDlg(() {
                            busy = false;
                            err = e.toString().replaceAll('Exception: ', '');
                          });
                        }
                      } else {
                        final otp = otpCtrl.text.trim();
                        if (otp.length < 4) {
                          setDlg(() => err = 'Ingresa el código de 6 dígitos que llegó a tu correo.');
                          return;
                        }
                        setDlg(() {
                          busy = true;
                          err = null;
                        });
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          final res = await ProfileService.verifyEmailChange(otp);
                          final updatedEmail = res['email']?.toString() ?? newEmailCtrl.text.trim();
                          if (!mounted) return;
                          setState(() => _emailController.text = updatedEmail);
                          if (dCtx.mounted) Navigator.pop(dCtx);
                          messenger.showSnackBar(
                            SnackBar(content: Text('Correo actualizado a $updatedEmail')),
                          );
                        } catch (e) {
                          setDlg(() {
                            busy = false;
                            err = e.toString().replaceAll('Exception: ', '');
                          });
                        }
                      }
                    },
              child: busy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(otpSent ? 'Verificar y actualizar' : 'Enviar código'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Información personal',
          style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Stack(
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: AppColors.forestSoft,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primary, width: 2.5),
                      ),
                      child: ClipOval(
                        child: _imageFile != null
                            ? Image.file(_imageFile!, fit: BoxFit.cover)
                            : (_imageUrl != null && _imageUrl!.isNotEmpty)
                                ? Image.network(
                                    _imageUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.person_rounded,
                                      size: 48,
                                      color: AppColors.primary,
                                    ),
                                  )
                                : const Icon(
                                    Icons.person_rounded,
                                    size: 48,
                                    color: AppColors.primary,
                                  ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.background, width: 2.5),
                          ),
                          child: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              AnimatedBuilder(
                animation: Listenable.merge([_firstNameController, _lastNameController]),
                builder: (context, _) {
                  final full = '${_firstNameController.text} ${_lastNameController.text}'.trim();
                  return Text(
                    full.isEmpty ? 'Maria Mora' : full,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary),
                  );
                },
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('NOMBRE'),
                              TextField(
                                controller: _firstNameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(hintText: 'Ej: María'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('APELLIDO'),
                              TextField(
                                controller: _lastNameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(hintText: 'Ej: Mora'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _fieldLabel('CORREO ELECTRÓNICO (VERIFICADO)'),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _emailController,
                            readOnly: true,
                            decoration: const InputDecoration(
                              hintText: 'Ej: maria.mora@movana.ec',
                              prefixIcon: Icon(Icons.email_outlined, size: 19, color: AppColors.primary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _showVerifiedEmailChangeDialog,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: const Text('Cambiar', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _fieldLabel('TELÉFONO'),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedCountryCode,
                              items: _countryCodes
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c['code'],
                                      child: Text('${c['flag']} ${c['code']}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _selectedCountryCode = v);
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(hintText: 'Ej: 0991234567'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('FECHA DE NACIMIENTO'),
                              TextField(
                                controller: _dobController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [DateSlashInputFormatter()],
                                decoration: const InputDecoration(
                                  hintText: 'dd/mm/aaaa',
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('GÉNERO'),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: ['Female', 'Male', 'Prefer not to say'].contains(_selectedGender)
                                    ? _selectedGender
                                    : 'Female',
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Female',
                                    child: Text('Femenino', overflow: TextOverflow.ellipsis, maxLines: 1),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Male',
                                    child: Text('Masculino', overflow: TextOverflow.ellipsis, maxLines: 1),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Prefer not to say',
                                    child: Text('Prefiero no decir', overflow: TextOverflow.ellipsis, maxLines: 1),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedGender = val);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _fieldLabel('CIUDAD / REGIÓN'),
                    TextField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        hintText: 'Ej: Guayaquil, Ecuador',
                        prefixIcon: Icon(Icons.location_on_outlined, size: 19, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: _isSaving ? null : _handleSave,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Guardar cambios'),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
