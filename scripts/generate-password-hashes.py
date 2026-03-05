#!/usr/bin/env python3
# ============================================================
# Vitapay - Generate SHA-512 Password Hashes for Ansible Vault
#
# Usage:
#   # 1 password chung cho cả 3 users:
#   python3 scripts/generate-password-hashes.py --shared "Vitapay@2024!"
#
#   # Tự nhập password riêng từng user:
#   python3 scripts/generate-password-hashes.py
#
#   # Tự generate password mạnh ngẫu nhiên:
#   python3 scripts/generate-password-hashes.py --auto
# ============================================================

import crypt
import getpass
import argparse
import sys
import random
import string


USERS = ["hungnv", "hunghv", "hieudd"]


def generate_hash(password: str) -> str:
    salt = crypt.mksalt(crypt.METHOD_SHA512)
    return crypt.crypt(password, salt)


def generate_random_password(length: int = 20) -> str:
    lower   = string.ascii_lowercase
    upper   = string.ascii_uppercase
    digits  = string.digits
    special = "@#$%^&*_+-="
    pwd = [random.choice(lower), random.choice(upper),
           random.choice(digits), random.choice(special)]
    pwd += random.choices(lower + upper + digits + special, k=length - 4)
    random.shuffle(pwd)
    return "".join(pwd)


def print_vault_block(results: dict):
    print()
    print("=" * 65)
    print("  PASTE VÀO group_vars/vault.yml")
    print("=" * 65)
    print()
    for username, data in results.items():
        print(f"vault_user_{username}_password:      \"{data['password']}\"")
        print(f"vault_user_{username}_password_hash: \"{data['hash']}\"")
        print()
    print("=" * 65)
    print()
    print("Sau khi paste, encrypt vault:")
    print("  ansible-vault encrypt group_vars/vault.yml")
    print()


def main():
    parser = argparse.ArgumentParser(
        description="Generate SHA-512 hashes cho Ansible vault"
    )
    parser.add_argument("--shared", metavar="PASSWORD",
                        help="Dùng 1 password chung cho cả 3 users")
    parser.add_argument("--auto", action="store_true",
                        help="Tự generate password mạnh ngẫu nhiên cho từng user")
    args = parser.parse_args()

    print()
    print("=" * 65)
    print("  Vitapay - Password Hash Generator (SHA-512)")
    print("=" * 65)
    print()

    results = {}

    if args.shared:
        # 1 password chung, mỗi user vẫn có salt riêng
        password = args.shared
        print(f"  Password chung: {password}")
        print()
        for username in USERS:
            pwd_hash = generate_hash(password)
            results[username] = {"password": password, "hash": pwd_hash}
            print(f"  ✓ {username}: hash generated")

    elif args.auto:
        print("  Tự generate password ngẫu nhiên cho từng user:")
        print()
        for username in USERS:
            password = generate_random_password()
            pwd_hash = generate_hash(password)
            results[username] = {"password": password, "hash": pwd_hash}
            print(f"  {username}: {password}")

    else:
        # Interactive: nhập từng user
        for username in USERS:
            print(f"Password cho user '{username}':")
            password = getpass.getpass("  Password: ")
            confirm  = getpass.getpass("  Confirm:  ")
            if password != confirm:
                print(f"  ✗ Passwords không khớp cho {username}! Bỏ qua.")
                continue
            if len(password) < 8:
                print(f"  ✗ Password quá ngắn (tối thiểu 8 ký tự)! Bỏ qua.")
                continue
            pwd_hash = generate_hash(password)
            results[username] = {"password": password, "hash": pwd_hash}
            print(f"  ✓ OK\n")

    if not results:
        print("Không có hash nào được tạo.")
        sys.exit(1)

    print_vault_block(results)


if __name__ == "__main__":
    main()
