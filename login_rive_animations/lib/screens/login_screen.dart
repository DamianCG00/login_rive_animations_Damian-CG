import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart';
import 'dart:async'; //3.1 Importar el timer
import 'package:firebase_auth/firebase_auth.dart';
import 'products_screen.dart';
import 'signup_screen.dart';
import '../services/x_auth_service.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {


  //Control para mostrar/ocultar contraseña
  bool _isObscure = true;

  //1.1 Crear el cerebro de la animación
  StateMachineController? _controller;

  //paso 1.2 SMI: StateMachineInput / Entrada de maquina de estado
  SMIBool? _isChecking;
  SMIBool? _isHandsUp;
  SMITrigger? _trigSuccess;
  SMITrigger? _trigFail;
  SMINumber? _numLook;


  //3.2 TImer para detener la mirada al dejar de escribir
  Timer? _typingDebounce;

  // 2.1 Crear variables para FocusNode
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();


  //4.1 Controller para manipular el texto escrito por el usuario
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  //4.2 Errores para mostrar en la UI
  String? emailError;
  String? passError;

  bool _isLoading = false;

   // 4.3 Validadores
  bool isValidEmail(String email) {
    final re = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return re.hasMatch(email);
  }

  bool isValidPassword(String pass) {
    // mínimo 8, una mayúscula, una minúscula, un dígito y un especial
    final re = RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,}$',
    );
    return re.hasMatch(pass);
  }

  //4.4 Accion al boton
  Future<void> _onLogin() async {
    //de lo que escribio el usuario, quita espacios en blanco
    final email = emailCtrl.text.trim();
    final pass = passCtrl.text; //NO SE RECOMIENDA COLOCAR EL TRIM EN LAS CONTRASEÑAS

    //Recalcular errores
    final hasEmptyFields = email.isEmpty || pass.isEmpty;

    //4.5 Avisar que hubo u cambio de estado y mostrarlo en la pantalla
    setState(() {
      emailError = null;
      passError = null;
    });

    //4.6 Cerrar el teclado y bajamos manos
    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);
    _numLook?.value = 50.0; //mirada neutral

    //4.7 Activar triggers
    if (hasEmptyFields) {
      _trigFail?.fire();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Credenciales inválidas. Verifica tu correo y contraseña.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await Future.delayed(const Duration(seconds: 2));
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: pass,
      );

      setState(() {
        _isLoading = false;
      });
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _trigFail?.fire();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Credenciales inválidas. Verifica tu correo y contraseña.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }
  Future<void> _onGoogleLogin() async {
    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);

    setState(() {
      _isLoading = true;
    });

    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);

      setState(() {
        _isLoading = false;
      });
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _trigFail?.fire();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo iniciar sesión con Google.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _onTwitterLogin() async {
    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);

    setState(() {
      _isLoading = true;
    });

    try {
      if (kIsWeb) {
        final twitterProvider = TwitterAuthProvider();
        await FirebaseAuth.instance.signInWithPopup(twitterProvider);
      } else {
        final xUser = await XAuthService.signInWithX();
        if (xUser == null) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
          });
          return;
        }
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('Twitter login FirebaseAuthException: ${e.code} - ${e.message}');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigFail?.fire();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error Twitter (${e.code}): ${e.message ?? ""}'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (e) {
      debugPrint('Twitter login error: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigFail?.fire();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo iniciar sesión con Twitter (X): $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }
  

  Future<void> _showForgotPasswordDialog() async {
    final resetCtrl = TextEditingController(text: emailCtrl.text.trim());
    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Recuperar contraseña'),
          content: TextField(
            controller: resetCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Correo registrado',
              hintText: 'usuario@tecdesoftware.edu.mx',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final targetEmail = resetCtrl.text.trim();
                if (targetEmail.isEmpty) return;
                Navigator.pop(dialogContext);
                try {
                  await FirebaseAuth.instance.sendPasswordResetEmail(
                    email: targetEmail,
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Correo de recuperación enviado a $targetEmail'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No se pudo enviar el correo de recuperación'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
              child: const Text('Enviar correo'),
            ),
          ],
        );
      },
    );
  }

  //2.2 Crear los listeners (oyentes/chismosos)

  @override
  void initState() {
    super.initState();
    _emailFocusNode.addListener((){
      if (_emailFocusNode.hasFocus) {
        if(_isHandsUp != null) {
          //ojos sin cerrar
          _isHandsUp?.change(false);

          //3.3 Mirada neutral
          _numLook?.value = 50; //mirada neutral
        }
      }
    });
    _passwordFocusNode.addListener((){
      //Manos arriba en password
      _isHandsUp?.change(_passwordFocusNode.hasFocus);
    });
  }
  

  @override
  Widget build(BuildContext context) {
    //Obtener el tamaño de la pantalla del dispositivo
    final Size size = MediaQuery.of(context).size;


    return Scaffold(
      body: SingleChildScrollView(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20 ),
            child: Column(
              children: [
                SizedBox(
                  width: size.width,
                  height: 200,
                  child: RiveAnimation.asset(
                  'assets/login-bear-animation.riv', 
                  stateMachines: ['Login Machine'],
                  //1.3 Vincular la animacion
                  onInit: (artboard) {
                    _controller = StateMachineController.fromArtboard(
                      artboard, 
                      'Login Machine',
                      );
                    //1.4 Verificar que inicio bien
                    if (_controller == null) return;


                    //Agregar el controlador al tablero
                    artboard.addController(_controller!);

                    //Vincular las variables
                    _isChecking = _controller!.findSMI('isChecking');
                    _isHandsUp = _controller!.findSMI('isHandsUp');
                    _trigSuccess = _controller!.findSMI('trigSuccess');
                    _trigFail = _controller!.findSMI('trigFail');
                    _numLook = _controller!.findSMI('numLook');




                  }

                  )
                  ),
                  //Para separar
                  const SizedBox(height: 10),
                  //Email
                  TextField(
                    //4.8 Vincular controller
                    controller: emailCtrl,  

                    //2.3 asignar foco al campo de texto
                    focusNode: _emailFocusNode,

                    //1.5 Vincular a campos de texto
                    onChanged: (value){
                      if (_isHandsUp != null){
                        //no tapes los ojos
                        //_isHandsUp!.change(false); //Esto ya esta puesto arriba en 2.1
                      }

                      //si isCheking es null
                      if (_isChecking == null) return;

                      //Activar el modo chismoso
                      _isChecking!.change(true);

                      //3.4 Implementar numLook
                      //Ajustes del 0 al 100
                      //80 es medida de calibracion. clamp es el rango "(abrazadera)"
                      final look = (value.length / 50.0 * 100).clamp(0.0, 100.0);
                      _numLook?.value = look;

                      //3.5 Debounce: si  vuelve a teclar reinicia el contador
                      _typingDebounce?.cancel(); //cancelamos cualquier timer existente
                      //crear nuevo timer
                      _typingDebounce = Timer(const Duration(seconds: 3),(){
                        //si se cierra la pantalla (!mounted)
                        if(!mounted) return;
                        _isChecking?.change(false);
                      });

                    },

                    //Para mostrar un tipo de teclado
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      //4.9 Mostrar el texto de error

                      hintText: "Email",
                      prefixIcon: const Icon(Icons.email),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      
                      ),
                  ),
                  SizedBox(height: 10),
                  //Constraseña
                  TextField(
                    //4.8 Vincular controller
                    controller: passCtrl,
                    //2.3 Asignar foco al campo de texto
                    focusNode: _passwordFocusNode,
                    onChanged: (value){
                    
                    
                      //1.5 Vincular a campos de texto
                      if (_isChecking != null){
                        //no tapes los ojos
                        //_isChecking!.change(false);
                      }

                      //si isCheking es null
                      if (_isHandsUp == null) return;

                      //Activar el modo chismoso
                      _isHandsUp!.change(true);
                    },
                    obscureText: _isObscure,
                    decoration: InputDecoration(
                      //4.9 Mostrar el texto de error
                      
                      hintText: "Password",
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                      icon: Icon(
                        _isObscure ? Icons.visibility : Icons.visibility_off,
                      ), // El icono se cierra aquí correctamente
                      onPressed: () {
                        // Para refrescar el icono
                        setState(() {
                          _isObscure = !_isObscure;
                        });
                      },
                    ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),

                    ),
                  ),
                  SizedBox(height: 10),
                  SizedBox(
                    width: size.width,
                    child: GestureDetector(
                      onTap: _showForgotPasswordDialog,
                      child: const Text(
                        "Forgot Password?",
                        textAlign: TextAlign.right,
                        style: TextStyle(decoration: TextDecoration.underline),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                  MaterialButton(
                    minWidth: size.width,
                    height: 50,
                    color: Colors.purple,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onPressed: _onLogin,
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Login',
                            style: TextStyle(color: Colors.white),
                          ),
                  ),
                  
                                    const SizedBox(height: 12),
                  SizedBox(
                    width: size.width,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _onGoogleLogin,
                      icon: const Icon(Icons.g_mobiledata, size: 28),
                      label: const Text('Continuar con Google'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: size.width,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _onTwitterLogin,
                      icon: const Icon(Icons.alternate_email, size: 20, color: Colors.black),
                      label: const Text(
                        'Continuar con Twitter (X)',
                        style: TextStyle(color: Colors.black),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.black87),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                    const SizedBox(height: 20),
                    // No tienes cuenta? Creala
                    SizedBox(
                      width: size.width,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                        const Text("Don't have a account?"),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SignUpScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            "Register",
                            style: TextStyle(
                              color: Colors.black,
                              decoration: TextDecoration.underline,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),


                      ],
                    ),
                    )


              ],
            ),
          )
        ),
      ),
    );
  }
  @override
  void dispose(){
    //4.10 Liberar controllers
    emailCtrl.dispose();
    passCtrl.dispose();

    //paso 2.4 liberar recursos de los FocusNode
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();

    //3.5 Liberar Timer
    _typingDebounce?.cancel();
    super.dispose();
  }
}