clear; clc; close all;

%% 1-2: ASCII
name = input('Введите имя и фамилию латиницей: ', 's');
codes = double(name);

bits = [];
for k = 1:length(codes)
    bits = [bits, bitget(codes(k), 8:-1:1)];
end

L = length(bits);
disp('Пункт 1-2. ASCII:');
disp(['L = ', num2str(L)]);
disp(num2str(bits, '%d'));

figure;
stairs(0:L-1, bits);
ylim([-0.2 1.2]);
grid on;
xlabel('Номер бита');
ylabel('Значение бита');
title('Битовая последовательность (ASCII)');

%% 3: CRC
G = [1 1 0 1 1 1 1 0]; % x^7+x^6+x^4+x^3+x^2+x
M = length(G) - 1;

crc = crc_generate(bits, G, M);
disp('Пункт 3. CRC:');
disp(['CRC: ', num2str(crc, '%d')]);

data_crc = [bits, crc];

%% 4: синхронизация
Len_G = 31; 
x0 = [0 1 1 0 0]; % 12
y0 = [1 0 0 1 1]; % 19 = 12 + 7
gold = gold_generate(x0, y0, Len_G);
disp('Пункт 4. Код Голда:');
disp(['Голд: ', num2str(gold, '%d')]);

tx_bits = [gold, data_crc]; 
disp(['Всего бит: ', num2str(length(tx_bits))]);

figure;
stairs(0:length(tx_bits)-1, tx_bits);
ylim([-0.2 1.2]);
grid on;
xlabel('Номер бита');
ylabel('Значение бита');
title('Синхронизация + данные + CRC');

%% 5: биты во временные отсчёты
N = 10; % число отсчётов на один бит

signal_samples = repelem(tx_bits, N);

disp('Пункт 5. Биты в отсчеты:');
disp(['Количество отсчётов: ', num2str(length(signal_samples))]);

figure;
stairs(0:length(signal_samples)-1, signal_samples);
ylim([-0.2 1.2]);
grid on;
xlabel('Временные отсчёты');
ylabel('Амплитуда');
title('Передаваемый сигнал');

%% 6: задержка
Signal = zeros(1, 2 * length(signal_samples));

disp('Пункт 6. Задержка:');
delay = input(['Введите задержку от 0 до ', num2str(length(signal_samples)), ': ']);

Signal(delay+1 : delay+length(signal_samples)) = signal_samples;

figure;
stairs(0:length(Signal)-1, Signal);
ylim([-0.2 1.2]);
grid on;
xlabel('Временные отсчёты');
ylabel('Амплитуда');
title('Сигнал с задержкой');

%% 7: шум
disp('Пункт 7. Шум:')
sigma = input('Введите sigma: ');

noise = normrnd(0, sigma, 1, length(Signal));

noisy_signal = Signal + noise;

figure;
plot(0:length(noisy_signal)-1, noisy_signal);
grid on;
xlabel('Временные отсчёты');
ylabel('Амплитуда');
title('Принятый сигнал с шумом');

%% 8: корреляция

gold_samples = repelem(gold, N);
gold_bipolar = 2 * gold_samples - 1;
received = 2 * noisy_signal - 1;

[corr_values, lags] = xcorr(received, gold_bipolar);

[~, idx] = max(corr_values);
start_sample = lags(idx);
disp('Пункт 8. Корреляция:')
disp(['Найденная задержка: ', num2str(start_sample), ' отсчетов']);

received_signal = noisy_signal(start_sample+1:end);

%% 9: Демодуляция
P = 0.5;

decoded_bits = decode_bits(received_signal, N, P, L+M+Len_G);

disp('Пункт 9. Восстановленные биты:');
disp(['Количество бит: ', num2str(length(decoded_bits))]);
disp(num2str(decoded_bits, '%d'));

%% 10: удаление синхропослед
decoded_bits = decoded_bits(Len_G+1:end);

disp('Пункт 10. Последовательность после удаления синхросигнала:');
disp(num2str(decoded_bits, '%d'));

%% 11: Проверка CRC
crc_check = crc_receive(decoded_bits, G, M);
if all(crc_check == 0)
    disp('Пункт 11. Ошибок при передаче не обнаружено.');
else
    disp('Пункт 11. Обнаружена ошибка при передаче!');
end

disp(['Остаток CRC: ', num2str(crc_check)]);

%% 12: ASCII-декод
if all(crc_check == 0)
    data_bits = decoded_bits(1:end-M);
    n_chars = length(data_bits) / 8;

    received_text = '';
    for k = 1:n_chars
        byte = data_bits((k-1)*8+1 : k*8); 
        code = sum(byte .* 2.^(7:-1:0)); 
        received_text = [received_text, char(code)];
    end

    disp('Пункт 12. Принятый текст:');
    disp(received_text);
else
    disp('Пункт 12. Текст не декодируется: обнаружена ошибка CRC.');
end

%% 13: спектры
fs = 1000;
N_list = [round(N/2), N, 2*N];
colors = lines(3);
leg = {};
for n = 1:3
    leg{end+1} = sprintf('N = %d', N_list(n));
end

figure;

subplot(2, 1, 1); hold on;
for n = 1:3
    x = repelem(tx_bits, N_list(n));
    Ls = length(x);
    f = (0:floor(Ls/2)) * fs / Ls;
    X = abs(fft(x)) / Ls;
    plot(f, X(1:floor(Ls/2)+1), 'Color', colors(n, :));
end
grid on;
xlim([0 fs/2]);
xlabel('Частота, Гц');
ylabel('Амплитуда');
title('Спектр передаваемого сигнала');
legend(leg);

subplot(2, 1, 2); hold on;
for n = 1:3
    x = repelem(tx_bits, N_list(n));
    Ls = length(x);
    xn = x + sigma * randn(1, Ls);
    f = (0:floor(Ls/2)) * fs / Ls;
    Xn = abs(fft(xn)) / Ls;
    plot(f, Xn(1:floor(Ls/2)+1), 'Color', colors(n, :));
end
grid on;
xlim([0 fs/2]);
xlabel('Частота, Гц');
ylabel('Амплитуда');
title('Спектр принимаемого (зашумлённого) сигнала');
legend(leg);

%% func
function crc = crc_generate(data, G, M)
    work = [data, zeros(1, M)];
    for i = 1:length(data)
        if work(i) == 1 % старший бит окна 1, xor с полиномом
            work(i:i+M) = xor(work(i:i+M), G);
        end % иначе XOR с 0000
    end
    crc = work(end-M+1:end);
end

function crc = crc_receive(data, G, M)
    work = data;
    for i = 1:length(data)-M
        if work(i) == 1
            work(i:i+M) = xor(work(i:i+M), G);
        end
    end

    crc = work(end-M+1:end);
end 

function seq = gold_generate(x, y, len)
    seq = zeros(1, len);
    for t = 1:len
        seq(t) = xor(x(5), y(5));
        x1 = xor(x(4), x(5)); 
        y1 = xor(y(2), y(5)); 
        x = [x1, x(1:4)];
        y = [y1, y(1:4)];
    end
end

function bits = decode_bits(signal, N, P, count)
    bits = zeros(1, count);

    for k = 1:count
        samples = signal((k-1)*N+1 : k*N);
        avg = mean(samples);

        if avg >= P
            bits(k) = 1;
        else
            bits(k) = 0;
        end
    end
end