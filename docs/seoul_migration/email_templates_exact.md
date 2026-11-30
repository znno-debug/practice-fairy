# practice-fairy email templates (exact copy, for lessonfairy)

Source: Supabase project zpfcocrqvmrotuiwpkru, read via Management API on 2026-12-01.

## Confirm sign up

**Subject:**

```
[레슨요정] 이메일 인증번호
```

**Body (source):**

```html
<h2>레슨요정 이메일 인증</h2>
<p>아래 인증번호를 레슨요정 가입 화면에 입력해 주세요.</p>
<p style="font-size:28px;font-weight:bold;letter-spacing:6px;">{{ .Token }}</p>
<p>인증번호는 1시간 동안 유효합니다. 본인이 요청하지 않았다면 이 메일을 무시해 주세요.</p>
```

## Invite user

**Subject:**

```
[레슨요정] 초대장이 도착했어요
```

**Body (source):**

```html
<h2>레슨요정에 초대되었어요</h2>
<p>아래 버튼을 눌러 초대를 수락하고 계정을 만들어 주세요.</p>
<p><a href="{{ .ConfirmationURL }}">초대 수락하기</a></p>
```

## Magic link

**Subject:**

```
[레슨요정] 로그인 링크
```

**Body (source):**

```html
<h2>레슨요정 로그인</h2>
<p>아래 버튼을 누르면 바로 로그인됩니다.</p>
<p><a href="{{ .ConfirmationURL }}">레슨요정 로그인하기</a></p>
<p>본인이 요청하지 않았다면 이 메일을 무시해 주세요.</p>
```

## Change email address

**Subject:**

```
[레슨요정] 이메일 주소 변경 확인
```

**Body (source):**

```html
<h2>레슨요정 이메일 주소 변경</h2>
<p>로그인 이메일을 {{ .Email }}에서 {{ .NewEmail }}(으)로 바꾸려면 아래 버튼을 눌러 주세요.</p>
<p><a href="{{ .ConfirmationURL }}">이메일 변경 확인하기</a></p>
<p>본인이 요청하지 않았다면 이 메일을 무시해 주세요.</p>
```

## Reset password

**Subject:**

```
[레슨요정] 비밀번호 재설정 안내
```

**Body (source):**

```html
<h2>레슨요정 비밀번호 재설정</h2>
<p>비밀번호 재설정을 요청하셨어요. 아래 버튼을 눌러 새 비밀번호를 설정해 주세요.</p>
<p><a href="{{ .ConfirmationURL }}">새 비밀번호 설정하기</a></p>
<p>이 링크는 1시간 동안 유효합니다. 본인이 요청하지 않았다면 이 메일을 무시해 주세요. 비밀번호는 바뀌지 않습니다.</p>
```

## Reauthentication

**Subject:**

```
[레슨요정] 본인 확인 인증번호 {{ .Token }}
```

**Body (source):**

```html
<h2>레슨요정 본인 확인</h2>
<p>아래 인증번호를 입력해 주세요.</p>
<p style="font-size:28px;font-weight:bold;letter-spacing:6px;">{{ .Token }}</p>
<p>본인이 요청하지 않았다면 이 메일을 무시해 주세요.</p>
```

