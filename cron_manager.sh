#!/bin/bash

# Скрипт за управление на Cron Jobs с текстово меню

CRON_FILE="/tmp/cron_jobs.txt"
BACKUP_FILE="$HOME/cron_backup_$(date +%Y%m%d_%H%M%S).txt"

# Цветове за изход
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Функция за показване на текущите cron jobs
show_cron_jobs() {
    echo -e "\n${BLUE}=== ТЕКУЩИ CRON JOBS ===${NC}\n"
    
    if [[ $EUID -eq 0 ]]; then
        echo "Системни cron jobs:"
        cat /etc/crontab 2>/dev/null || echo "Няма системни cron jobs"
        echo ""
    fi
    
    echo "Потребителски cron jobs:"
    crontab -l 2>/dev/null || echo "Няма потребителски cron jobs"
    
    echo -e "\n${GREEN}Active cron processes:${NC}"
    pgrep cron >/dev/null && echo "Cron service is running" || echo "Cron service is NOT running"
}

# Функция за добавяне на нов cron job
add_cron_job() {
    echo -e "\n${BLUE}=== ДОБАВЯНЕ НА НОВ CRON JOB ===${NC}"
    
    # Съхраняване на текущите cron jobs
    crontab -l > "$CRON_FILE" 2>/dev/null || touch "$CRON_FILE"
    
    echo "Примерен формат: * * * * * /path/to/command"
    echo "Поле 1: Минути (0-59)"
    echo "Поле 2: Часове (0-23)"
    echo "Поле 3: Дни от месеца (1-31)"
    echo "Поле 4: Месеци (1-12)"
    echo "Поле 5: Дни от седмицата (0-7, 0 и 7 са неделя)"
    
    echo -e "\n${YELLOW}Специални стойности:${NC}"
    echo "@reboot - при стартиране на системата"
    echo "@yearly / @annually - веднъж годишно"
    echo "@monthly - веднъж месечно"
    echo "@weekly - веднъж седмично"
    echo "@daily / @midnight - веднъж дневно"
    echo "@hourly - веднъж на час"
    
    echo -e "\nВъведете новия cron job:"
    read -r -p "Времеви интервал (или специална стойност): " cron_time
    read -r -p "Команда за изпълнение: " cron_command
    
    # Проверка дали е специална стойност
    if [[ "$cron_time" =~ ^@ ]]; then
        echo "$cron_time $cron_command" >> "$CRON_FILE"
    else
        # Проверка на формата
        if [[ "$cron_time" =~ ^([0-9*/, -]+ ){4}[0-9*/, -]+$ ]]; then
            echo "$cron_time $cron_command" >> "$CRON_FILE"
        else
            echo -e "${RED}Грешен формат на времевия интервал!${NC}"
            return 1
        fi
    fi
    
    # Зареждане на новия cron файл
    crontab "$CRON_FILE"
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}Cron job беше успешно добавен!${NC}"
        echo -e "${YELLOW}Добавен запис: $cron_time $cron_command${NC}"
    else
        echo -e "${RED}Грешка при добавяне на cron job!${NC}"
    fi
}

# Функция за редактиране на cron jobs
edit_cron_jobs() {
    echo -e "\n${BLUE}=== РЕДАКТИРАНЕ НА CRON JOBS ===${NC}"
    
    # Проверка за редактор
    if [ -n "$VISUAL" ]; then
        editor="$VISUAL"
    elif [ -n "$EDITOR" ]; then
        editor="$EDITOR"
    else
        editor="nano"
    fi
    
    echo -e "Редактиране на cron jobs с $editor..."
    
    # Създаване на резервно копие
    crontab -l > "$BACKUP_FILE" 2>/dev/null
    
    # Редактиране
    crontab -e
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}Cron jobs бяха успешно редактирани!${NC}"
        echo -e "${YELLOW}Резервно копие: $BACKUP_FILE${NC}"
    else
        echo -e "${RED}Грешка при редактиране на cron jobs!${NC}"
    fi
}

# Функция за изтриване на cron jobs
delete_cron_jobs() {
    echo -e "\n${BLUE}=== ИЗТРИВАНЕ НА CRON JOBS ===${NC}"
    
    # Създаване на резервно копие
    crontab -l > "$BACKUP_FILE" 2>/dev/null
    
    echo "Текущи cron jobs:"
    crontab -l 2>/dev/null | cat -n
    
    read -r -p "Въведете номера на реда за изтриване (или 'all' за изтриване на всички): " choice
    
    if [[ "$choice" == "all" ]]; then
        crontab -r
        echo -e "${GREEN}Всички cron jobs бяха изтрити!${NC}"
    elif [[ "$choice" =~ ^[0-9]+$ ]]; then
        # Изтриване на конкретен ред
        crontab -l | sed "${choice}d" > "$CRON_FILE"
        crontab "$CRON_FILE"
        echo -e "${GREEN}Cron job $choice беше изтрит!${NC}"
    else
        echo -e "${RED}Невалиден избор!${NC}"
    fi
}

# Функция за бекъп на cron jobs
backup_cron_jobs() {
    echo -e "\n${BLUE}=== БЕКАП НА CRON JOBS ===${NC}"
    
    backup_file="$HOME/cron_backup_$(date +%Y%m%d_%H%M%S).txt"
    crontab -l > "$backup_file" 2>/dev/null
    
    if [ -s "$backup_file" ]; then
        echo -e "${GREEN}Бекапът е създаден: $backup_file${NC}"
        echo "Съдържание:"
        cat "$backup_file"
    else
        echo -e "${YELLOW}Няма cron jobs за бекъп${NC}"
        rm -f "$backup_file"
    fi
}

# Функция за възстановяване от бекъп
restore_cron_jobs() {
    echo -e "\n${BLUE}=== ВЪЗСТАНОВЯВАНЕ ОТ БЕКАП ===${NC}"
    
    echo "Налични бекап файлове:"
    ls -1 $HOME/cron_backup_*.txt 2>/dev/null | cat -n
    
    if [ $? -ne 0 ]; then
        echo -e "${RED}Няма налични бекап файлове!${NC}"
        return 1
    fi
    
    read -r -p "Въведете номера на файла за възстановяване: " choice
    
    backup_files=($HOME/cron_backup_*.txt)
    if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -le "${#backup_files[@]}" ]; then
        selected_file="${backup_files[$((choice-1))]}"
        echo -e "Възстановяване от: $selected_file"
        
        # Създаване на резервно копие на текущите настройки
        current_backup="$HOME/cron_current_before_restore_$(date +%Y%m%d_%H%M%S).txt"
        crontab -l > "$current_backup" 2>/dev/null
        
        # Възстановяване
        crontab "$selected_file"
        
        echo -e "${GREEN}Cron jobs бяха успешно възстановени!${NC}"
        echo -e "${YELLOW}Резервно копие на предишните настройки: $current_backup${NC}"
    else
        echo -e "${RED}Невалиден избор!${NC}"
    fi
}

# Главно меню
main_menu() {
    while true; do
        echo -e "\n${BLUE}=== CRON JOB МЕНЮ ===${NC}"
        echo "1. Покажи текущите cron jobs"
        echo "2. Добави нов cron job"
        echo "3. Редактирай cron jobs"
        echo "4. Изтрий cron jobs"
        echo "5. Направи бекъп на cron jobs"
        echo "6. Възстанови от бекъп"
        echo "7. Тествай cron команда"
        echo "8. Провери състояние на cron служба"
        echo "9. Изход"
        
        read -r -p "Изберете опция [1-9]: " choice
        
        case $choice in
            1)
                show_cron_jobs
                ;;
            2)
                add_cron_job
                ;;
            3)
                edit_cron_jobs
                ;;
            4)
                delete_cron_jobs
                ;;
            5)
                backup_cron_jobs
                ;;
            6)
                restore_cron_jobs
                ;;
            7)
                echo -e "\n${BLUE}=== ТЕСТ НА КОМАНДА ===${NC}"
                read -r -p "Въведете команда за тестване: " test_cmd
                echo -e "${YELLOW}Изход от командата:${NC}"
                eval "$test_cmd"
                ;;
            8)
                echo -e "\n${BLUE}=== СЪСТОЯНИЕ НА CRON СЛУЖБА ===${NC}"
                if command -v systemctl &> /dev/null; then
                    systemctl status cron
                elif command -v service &> /dev/null; then
                    service cron status
                else
                    echo "Не мога да проверя състоянието на службата"
                fi
                ;;
            9)
                echo -e "${GREEN}Довиждане!${NC}"
                rm -f "$CRON_FILE"
                exit 0
                ;;
            *)
                echo -e "${RED}Невалиден избор! Моля, изберете от 1 до 9.${NC}"
                ;;
        esac
        
        echo -e "\n${YELLOW}Натиснете Enter за продължение...${NC}"
        read -r
    done
}

# Начало на скрипта
clear
echo -e "${GREEN}Cron Job Management Script${NC}"
echo "======================================"

# Проверка дали crontab е наличен
if ! command -v crontab &> /dev/null; then
    echo -e "${RED}crontab не е инсталиран!${NC}"
    
    # Опит за инсталация в зависимост от дистрибуцията
    if [ -f /etc/debian_version ]; then
        echo "Опитвам се да инсталирам cron..."
        sudo apt-get update && sudo apt-get install -y cron
    elif [ -f /etc/redhat-release ]; then
        echo "Опитвам се да инсталирам cronie..."
        sudo yum install -y cronie
    else
        echo "Моля, инсталирайте cron ръчно за вашата дистрибуция"
        exit 1
    fi
fi

# Стартиране на главното меню
main_menu