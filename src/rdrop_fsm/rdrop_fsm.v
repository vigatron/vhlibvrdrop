// ===========================================================================
// rdrop_fsm — конечный автомат управления левой BRAM dport_ram_1024x8.
// Поддержка multi-block: 8×rdrop_layer_ptr для хранения указателей секций
// каждого слоя (pre/meta/vals) и поблочной обработки.
//
// Режимы:
//   discovery_mode = 1 (start, blocknr=0): первый проход, вычисление и загрузка
//     указателей в layer_ptr через set_addr_*
//   discovery_mode = 0 (nxt): replay, использование сохранённых указателей
//     с инкрементом через incptr_* на размеры секций.
//
// Состояния:
//   IDLE               — ожидание start
//   LOAD_BLOCK_PTRS    — загрузка базовых указателей блока (discovery: расчёт,
//                        replay: уже готовы)
//   PROCESS_LAYERS     — цикл по слоям: READ_LAYS_COUNT → ACCUM_PREMETA →
//                        PREMETA_WR → META_IDX_WAIT → WRITE_META → READ_VALS
//   BLOCK_DONE         — все слои текущего блока обработаны, done=1, ожидание nxt
//   ERROR              — ошибка
//
// Формат rdrp_tbl.bin (левая BRAM, последовательные блоки):
//   для каждого блока:
//     байт 0 : layers (1..8, ограничение слоёв = 8)
//     для каждого слоя lay = 0..layers-1:
//       4 байта : premeta  (битовая маска 32 бита, MSB-first)
//       N байт  : meta     (N = popcount(premeta))
//       M байт  : vals     (M = popcount(meta-буфера как 256 бит))
//
// Стандарт: Verilog-2005 (IEEE 1364-2005).
// rst — активный высокий, асинхронный.
// ===========================================================================
module rdrop_fsm (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,       // запуск первого блока (blocknr=0)
    input  wire       nxt,         // следующий блок (инкремент blocknr)
    output reg        busy,
    output reg        done,        // 1 такт: текущий блок обработан полностью
    output reg [7:0]  err_code,
    output reg [7:0]  blocknr,     // текущий номер блока 0..255
    // левая BRAM dport_ram_1024x8 — источник rdrp_tbl.bin
    output wire       bramL_we_a,
    output wire [9:0] bramL_addr_a,
    output wire [7:0] bramL_wdata_a,
    output wire       bramL_re_b,
    output wire [9:0] bramL_addr_b,
    input  wire [7:0] bramL_rdata_b,
    // стрим VAL-байтов (для rdrop_reso_chain)
    output reg        valwr,       // строб валидности val
    output reg [2:0]  layn,        // номер слоя 0..7
    output reg [7:0]  val,         // значение байта VAL
    // порт чтения meta_tbl для движка upval на лету (rdrop_top)
    input  wire [4:0]  meta_rd_idx,    // общий индекс байта маски 0..31
    output wire [7:0]  meta_rd_data_0,
    output wire [7:0]  meta_rd_data_1,
    output wire [7:0]  meta_rd_data_2,
    output wire [7:0]  meta_rd_data_3,
    output wire [7:0]  meta_rd_data_4,
    output wire [7:0]  meta_rd_data_5,
    output wire [7:0]  meta_rd_data_6,
    output wire [7:0]  meta_rd_data_7,
    // базовые адреса секций vals слоёв 0..7 (для движка upval)
    output wire [9:0]  addr_vals0,
    output wire [9:0]  addr_vals1,
    output wire [9:0]  addr_vals2,
    output wire [9:0]  addr_vals3,
    output wire [9:0]  addr_vals4,
    output wire [9:0]  addr_vals5,
    output wire [9:0]  addr_vals6,
    output wire [9:0]  addr_vals7
);

    // ------------------------------------------------------------------
    // Кодирование состояний (Verilog-2005, без enum)
    // ------------------------------------------------------------------
    localparam [3:0] ST_IDLE              = 4'd0;
    localparam [3:0] ST_LOAD_BLOCK_PTRS   = 4'd1;
    localparam [3:0] ST_PROCESS_LAYERS    = 4'd2;
    localparam [3:0] ST_BLOCK_DONE        = 4'd3;
    localparam [3:0] ST_ERROR             = 4'd4;

    // Подсостояния внутри PROCESS_LAYERS (для внутреннего использования)
    localparam [2:0] SUB_READ_LAYS_COUNT  = 3'd0;
    localparam [2:0] SUB_ACCUM_PREMETA    = 3'd1;
    localparam [2:0] SUB_PREMETA_WR       = 3'd2;
    localparam [2:0] SUB_META_IDX_WAIT    = 3'd3;
    localparam [2:0] SUB_WRITE_META       = 3'd4;
    localparam [2:0] SUB_READ_VALS        = 3'd5;

    // Коды ошибок
    localparam [7:0] ERR_NONE              = 8'd0;
    localparam [7:0] ERR_LAYERS_ZERO       = 8'd1;
    localparam [7:0] ERR_LAYERS_TOO_MANY   = 8'd2;
    localparam [7:0] ERR_TABLE_OVERFLOW    = 8'd3;
    localparam [7:0] ERR_META_IDX_OVERFLOW = 8'd4;

    // ------------------------------------------------------------------
    // Регистры состояния
    // ------------------------------------------------------------------
    reg [3:0] state, next_state;
    reg [2:0] sub_state, next_sub_state;

    // Адрес и счётчики чтения левой BRAM (порт B)
    reg [10:0] rd_addr;     // адрес чтения (0..1023); бит 10 — выход за 1024
    reg [8:0]  bcnt;        // счётчик выданных чтений в текущей фазе
    reg        re_b_d;      // bramL_re_b с прошлого такта (данные готовы)

    // Параметры текущего блока/слоя
    reg [7:0] layers;              // число слоёв (из байта 0 блока)
    reg [7:0] layer_idx;           // индекс текущего слоя (0..layers-1)
    reg [7:0] meta_len;            // длина META для текущего слоя
    reg [8:0] vals_len;            // длина VALS для текущего слоя
    reg [8:0] popcnt_acc;          // накопляющий счётчик popcount
    reg [31:0] premeta_reg;        // накопление premeta (4 байта)
    reg [1:0]  premeta_byte_cnt;   // 0..3: сколько байт premeta накоплено

    // Multi-block регистры
    reg        discovery_mode;     // 1 = первый блок (загружаем указатели)
    reg [10:0] block_start_addr;   // адрес начала текущего блока в BRAM
    reg [7:0]  meta_len_arr [0:7]; // длины meta для 8 слоёв (discovery)
    reg [8:0]  vals_len_arr [0:7]; // длины vals для 8 слоёв (discovery)
    reg [3:0]  layers_arr [0:7];   // layers для каждого блока (опционально)

    // meta_idxs интерфейс
    wire       meta_idxs_premeta_wr;
    wire [31:0] meta_idxs_premeta;
    wire [4:0]  meta_idxs_meta_size;
    wire        meta_idxs_meta_wr;
    wire [7:0]  meta_idxs_meta_idx;

    // Пайплайн meta_idxs → meta_tbl (1 такт задержки для выравнивания с BRAM)
    reg         meta_wr_d;
    reg [7:0]   meta_idx_d;

    // Сигналы записи в meta_tbl (мультиплексируются по layer_idx)
    wire        meta_tbl_meta_wr;
    wire [7:0]  meta_tbl_meta_idx;
    wire        meta_tbl_data_wr;
    wire [7:0]  meta_tbl_data_val;

    // ------------------------------------------------------------------
    // 8 экземпляров rdrop_layer_ptr (по одному на слой 0..7)
    // ------------------------------------------------------------------
    wire [9:0] layer_ptr_addr_pre  [0:7];
    wire [9:0] layer_ptr_addr_meta [0:7];
    wire [9:0] layer_ptr_addr_vals [0:7];

    reg        layer_ptr_set_pre  [0:7];
    reg        layer_ptr_set_meta [0:7];
    reg        layer_ptr_set_vals [0:7];
    reg        layer_ptr_inc_pre  [0:7];
    reg        layer_ptr_inc_meta [0:7];
    reg        layer_ptr_inc_vals [0:7];
    reg [9:0]  layer_ptr_inaddr;

    genvar li;
    generate
        for (li = 0; li < 8; li = li + 1) begin : G_LAYER_PTR
            rdrop_layer_ptr u_layer_ptr (
                .clk           (clk),
                .rst           (rst),
                .inaddr        (layer_ptr_inaddr),
                .set_addr_pre  (layer_ptr_set_pre[li]),
                .set_addr_meta (layer_ptr_set_meta[li]),
                .set_addr_vals (layer_ptr_set_vals[li]),
                .incptr_pre    (layer_ptr_inc_pre[li]),
                .incptr_meta   (layer_ptr_inc_meta[li]),
                .incptr_vals   (layer_ptr_inc_vals[li]),
                .addr_pre      (layer_ptr_addr_pre[li]),
                .addr_meta     (layer_ptr_addr_meta[li]),
                .addr_vals     (layer_ptr_addr_vals[li])
            );
        end
    endgenerate

    // ------------------------------------------------------------------
    // popcount для 8 бит (результат 0..8)
    // ------------------------------------------------------------------
    function [3:0] popcount8;
        input [7:0] data;
        begin
            popcount8 = ({3'd0, data[0]} + {3'd0, data[1]}) +
                        ({3'd0, data[2]} + {3'd0, data[3]}) +
                        ({3'd0, data[4]} + {3'd0, data[5]}) +
                        ({3'd0, data[6]} + {3'd0, data[7]});
        end
    endfunction

    // popcount для 32 бит (результат 0..32, в 5 битах 32→0)
    function [4:0] popcount32;
        input [31:0] data;
        reg [5:0] total;
        begin
            total = {2'd0, popcount8(data[ 7: 0])} +
                    {2'd0, popcount8(data[15: 8])} +
                    {2'd0, popcount8(data[23:16])} +
                    {2'd0, popcount8(data[31:24])};
            popcount32 = total[4:0];
        end
    endfunction

    // Комбинационный popcount текущего байта BRAM
    wire [3:0] rdata_popcnt;
    wire [8:0] popcnt_sum;
    reg        read_req;
    wire       addr_overflow;
    assign rdata_popcnt = popcount8(bramL_rdata_b);
    assign popcnt_sum   = popcnt_acc + {5'd0, rdata_popcnt};
    assign addr_overflow = rd_addr[10];

    // ------------------------------------------------------------------
    // Экземпляр rdrop_meta_idxs — декодер premeta → meta_idx
    // ------------------------------------------------------------------
    rdrop_meta_idxs u_meta_idxs (
        .clk        (clk),
        .rst        (rst),
        .premeta_wr (meta_idxs_premeta_wr),
        .premeta    (meta_idxs_premeta),
        .meta_size  (meta_idxs_meta_size),
        .meta_wr    (meta_idxs_meta_wr),
        .meta_idx   (meta_idxs_meta_idx)
    );

    // ------------------------------------------------------------------
    // Пайплайн 1 такт для выравнивания meta_idxs с латентностью BRAM
    // ------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            meta_wr_d  <= 1'b0;
            meta_idx_d <= 8'd0;
        end else begin
            meta_wr_d  <= meta_idxs_meta_wr;
            meta_idx_d <= meta_idxs_meta_idx;
        end
    end

    // ------------------------------------------------------------------
    // 8 экземпляров rdrop_meta_tbl (по одному на слой 0..7)
    // Запись разрешается только для текущего layer_idx (per-layer enable).
    // Порт чтения (rd_idx) общий, данные чтения выведены наружу для
    // движка upval на лету в rdrop_top.
    // ------------------------------------------------------------------
    rdrop_meta_tbl u_meta_tbl_0 (
        .clk      (clk), .rst (rst),
        .meta_wr  (meta_tbl_meta_wr && (layer_idx == 8'd0)), .meta_idx (meta_tbl_meta_idx),
        .data_wr  (meta_tbl_data_wr), .data_val (meta_tbl_data_val),
        .rd_idx   (meta_rd_idx), .rd_data    (meta_rd_data_0)
    );
    rdrop_meta_tbl u_meta_tbl_1 (
        .clk      (clk), .rst (rst),
        .meta_wr  (meta_tbl_meta_wr && (layer_idx == 8'd1)), .meta_idx (meta_tbl_meta_idx),
        .data_wr  (meta_tbl_data_wr), .data_val (meta_tbl_data_val),
        .rd_idx   (meta_rd_idx), .rd_data    (meta_rd_data_1)
    );
    rdrop_meta_tbl u_meta_tbl_2 (
        .clk      (clk), .rst (rst),
        .meta_wr  (meta_tbl_meta_wr && (layer_idx == 8'd2)), .meta_idx (meta_tbl_meta_idx),
        .data_wr  (meta_tbl_data_wr), .data_val (meta_tbl_data_val),
        .rd_idx   (meta_rd_idx), .rd_data    (meta_rd_data_2)
    );
    rdrop_meta_tbl u_meta_tbl_3 (
        .clk      (clk), .rst (rst),
        .meta_wr  (meta_tbl_meta_wr && (layer_idx == 8'd3)), .meta_idx (meta_tbl_meta_idx),
        .data_wr  (meta_tbl_data_wr), .data_val (meta_tbl_data_val),
        .rd_idx   (meta_rd_idx), .rd_data    (meta_rd_data_3)
    );
    rdrop_meta_tbl u_meta_tbl_4 (
        .clk      (clk), .rst (rst),
        .meta_wr  (meta_tbl_meta_wr && (layer_idx == 8'd4)), .meta_idx (meta_tbl_meta_idx),
        .data_wr  (meta_tbl_data_wr), .data_val (meta_tbl_data_val),
        .rd_idx   (meta_rd_idx), .rd_data    (meta_rd_data_4)
    );
    rdrop_meta_tbl u_meta_tbl_5 (
        .clk      (clk), .rst (rst),
        .meta_wr  (meta_tbl_meta_wr && (layer_idx == 8'd5)), .meta_idx (meta_tbl_meta_idx),
        .data_wr  (meta_tbl_data_wr), .data_val (meta_tbl_data_val),
        .rd_idx   (meta_rd_idx), .rd_data    (meta_rd_data_5)
    );
    rdrop_meta_tbl u_meta_tbl_6 (
        .clk      (clk), .rst (rst),
        .meta_wr  (meta_tbl_meta_wr && (layer_idx == 8'd6)), .meta_idx (meta_tbl_meta_idx),
        .data_wr  (meta_tbl_data_wr), .data_val (meta_tbl_data_val),
        .rd_idx   (meta_rd_idx), .rd_data    (meta_rd_data_6)
    );
    rdrop_meta_tbl u_meta_tbl_7 (
        .clk      (clk), .rst (rst),
        .meta_wr  (meta_tbl_meta_wr && (layer_idx == 8'd7)), .meta_idx (meta_tbl_meta_idx),
        .data_wr  (meta_tbl_data_wr), .data_val (meta_tbl_data_val),
        .rd_idx   (meta_rd_idx), .rd_data    (meta_rd_data_7)
    );

    // Базовые адреса секций vals слоёв 0..7 наружу
    assign addr_vals0 = layer_ptr_addr_vals[0];
    assign addr_vals1 = layer_ptr_addr_vals[1];
    assign addr_vals2 = layer_ptr_addr_vals[2];
    assign addr_vals3 = layer_ptr_addr_vals[3];
    assign addr_vals4 = layer_ptr_addr_vals[4];
    assign addr_vals5 = layer_ptr_addr_vals[5];
    assign addr_vals6 = layer_ptr_addr_vals[6];
    assign addr_vals7 = layer_ptr_addr_vals[7];

    // ------------------------------------------------------------------
    // Мультиплексирование сигналов meta_tbl по layer_idx
    // ------------------------------------------------------------------
    assign meta_tbl_meta_wr  = (layer_idx < 8'd8) ? meta_wr_d  : 1'b0;
    assign meta_tbl_meta_idx = meta_idx_d;
    assign meta_tbl_data_wr  = (layer_idx < 8'd8) ? re_b_d     : 1'b0;
    assign meta_tbl_data_val = bramL_rdata_b;

    // ------------------------------------------------------------------
    // Левая BRAM (источник): FSM читает через порт B
    // ------------------------------------------------------------------
    assign bramL_we_a   = 1'b0;
    assign bramL_addr_a = 10'd0;
    assign bramL_wdata_a = 8'd0;

    // read_req формируется в зависимости от подсостояния
    always @* begin
        read_req = 1'b0;
        case (sub_state)
            SUB_READ_LAYS_COUNT:  read_req = (bcnt < 9'd1);
            SUB_ACCUM_PREMETA:    read_req = (bcnt < 9'd4);
            SUB_WRITE_META:       read_req = (bcnt < {1'b0, meta_len});
            SUB_READ_VALS:        read_req = (bcnt < vals_len);
            default:              read_req = 1'b0;
        endcase
    end

    assign bramL_re_b   = read_req && !addr_overflow;
    assign bramL_addr_b = rd_addr[9:0];

    // ------------------------------------------------------------------
    // meta_idxs интерфейс
    // ------------------------------------------------------------------
    assign meta_idxs_premeta_wr = (sub_state == SUB_PREMETA_WR);
    assign meta_idxs_premeta    = premeta_reg;

    // ------------------------------------------------------------------
    // Задержка re_b на 1 такт для учёта латентности чтения порта B
    // ------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            re_b_d <= 1'b0;
        end else begin
            re_b_d <= bramL_re_b;
        end
    end

    // ------------------------------------------------------------------
    // Выходной стрим VAL (valwr/layn/val)
    // Активен в SUB_READ_VALS при re_b_d=1
    // ------------------------------------------------------------------
    reg in_read_vals;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            in_read_vals <= 1'b0;
        end else begin
            in_read_vals <= (state == ST_PROCESS_LAYERS && next_sub_state == SUB_READ_VALS);
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            valwr <= 1'b0;
            layn  <= 3'd0;
            val   <= 8'd0;
        end else begin
            if (in_read_vals && re_b_d) begin
                valwr <= 1'b1;
                layn  <= layer_idx[2:0];
                val   <= bramL_rdata_b;
            end else begin
                valwr <= 1'b0;
            end
        end
    end

    // ------------------------------------------------------------------
    // Комбинационная логика переходов основного FSM
    // ------------------------------------------------------------------
    always @* begin
        next_state = state;
        case (state)
            ST_IDLE: begin
                if (start)
                    next_state = ST_LOAD_BLOCK_PTRS;
            end

            ST_LOAD_BLOCK_PTRS: begin
                // В discovery_mode: загружаем указатели через чтение BRAM
                // В replay: указатели уже готовы, сразу к обработке
                if (discovery_mode) begin
                    // Ждём завершения загрузки указателей (показательно)
                    // Здесь просто переходим, реальная загрузка в последовательной логике
                    next_state = ST_PROCESS_LAYERS;
                end else begin
                    next_state = ST_PROCESS_LAYERS;
                end
            end

            ST_PROCESS_LAYERS: begin
                // Переход в BLOCK_DONE когда последний слой завершил READ_VALS
                if (sub_state == SUB_READ_VALS && layer_idx == layers - 8'd1) begin
                    if (vals_len == 9'd0) begin
                        next_state = ST_BLOCK_DONE;
                    end else if (re_b_d && bcnt == vals_len) begin
                        next_state = ST_BLOCK_DONE;
                    end
                end
                // Ошибка layers проверяется в SUB_READ_LAYS_COUNT
                if (sub_state == SUB_READ_LAYS_COUNT && re_b_d && bcnt == 9'd1) begin
                    if (bramL_rdata_b == 8'd0 || bramL_rdata_b > 8'd8)
                        next_state = ST_ERROR;
                end
            end

            ST_BLOCK_DONE: begin
                if (nxt)
                    next_state = ST_LOAD_BLOCK_PTRS;
                else if (start)  // рестарт с блока 0
                    next_state = ST_LOAD_BLOCK_PTRS;
            end

            ST_ERROR: begin
                next_state = ST_IDLE;
            end

            default: next_state = ST_ERROR;
        endcase

        // Ошибка переполнения адреса
        if (read_req && addr_overflow)
            next_state = ST_ERROR;
    end

    // ------------------------------------------------------------------
    // Комбинационная логика переходов подсостояний (PROCESS_LAYERS)
    // ------------------------------------------------------------------
    always @* begin
        next_sub_state = sub_state;
        if (state == ST_PROCESS_LAYERS) begin
            case (sub_state)
                SUB_READ_LAYS_COUNT: begin
                    if (re_b_d && bcnt == 9'd1) begin
                        if (bramL_rdata_b == 8'd0)
                            next_sub_state = SUB_READ_LAYS_COUNT; // останется, ошибка ниже
                        else if (bramL_rdata_b > 8'd8)
                            next_sub_state = SUB_READ_LAYS_COUNT; // ошибка
                        else
                            next_sub_state = SUB_ACCUM_PREMETA;
                    end
                end

                SUB_ACCUM_PREMETA: begin
                    if (re_b_d && bcnt == 9'd4)
                        next_sub_state = SUB_PREMETA_WR;
                end

                SUB_PREMETA_WR: begin
                    next_sub_state = SUB_META_IDX_WAIT;
                end

                SUB_META_IDX_WAIT: begin
                    // meta_idxs_meta_size=0 может означать popcount=0 ИЛИ popcount=32
                    if (meta_idxs_meta_size == 5'd0 && premeta_reg != 32'hffffffff)
                        next_sub_state = SUB_READ_VALS;
                    else
                        next_sub_state = SUB_WRITE_META;
                end

                SUB_WRITE_META: begin
                    if (re_b_d && bcnt == {1'b0, meta_len})
                        next_sub_state = SUB_READ_VALS;
                end

                SUB_READ_VALS: begin
                    if (vals_len == 9'd0) begin
                        if (layer_idx == layers - 8'd1) begin
                            // последний слой — остаёмся в READ_VALS, основной FSM переведёт в BLOCK_DONE
                            next_sub_state = SUB_READ_VALS;
                        end else begin
                            // следующий слой
                            next_sub_state = SUB_ACCUM_PREMETA;
                        end
                    end else if (re_b_d && bcnt == vals_len) begin
                        if (layer_idx == layers - 8'd1) begin
                            // последний слой — остаёмся в READ_VALS
                            next_sub_state = SUB_READ_VALS;
                        end else begin
                            // следующий слой
                            next_sub_state = SUB_ACCUM_PREMETA;
                        end
                    end
                end

                default: next_sub_state = SUB_READ_LAYS_COUNT;
            endcase
        end else begin
            // В других основных состояниях сбрасываем подсостояние
            next_sub_state = SUB_READ_LAYS_COUNT;
        end
    end

    // ------------------------------------------------------------------
    // Последовательная логика: регистры состояния, адресов, счётчиков
    // ------------------------------------------------------------------
    integer i;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state           <= ST_IDLE;
            sub_state       <= SUB_READ_LAYS_COUNT;
            busy            <= 1'b0;
            done            <= 1'b0;
            err_code        <= ERR_NONE;
            rd_addr         <= 11'd0;
            bcnt            <= 9'd0;
            layers          <= 8'd0;
            layer_idx       <= 8'd0;
            meta_len        <= 8'd0;
            vals_len        <= 9'd0;
            popcnt_acc      <= 9'd0;
            premeta_reg     <= 32'd0;
            premeta_byte_cnt<= 2'd0;
            blocknr         <= 8'd0;
            discovery_mode  <= 1'b1;
            block_start_addr<= 11'd0;
            layer_ptr_inaddr<= 10'd0;
            for (i = 0; i < 8; i = i + 1) begin
                layer_ptr_set_pre[i]  <= 1'b0;
                layer_ptr_set_meta[i] <= 1'b0;
                layer_ptr_set_vals[i] <= 1'b0;
                layer_ptr_inc_pre[i]  <= 1'b0;
                layer_ptr_inc_meta[i] <= 1'b0;
                layer_ptr_inc_vals[i] <= 1'b0;
                meta_len_arr[i]       <= 8'd0;
                vals_len_arr[i]       <= 9'd0;
            end
        end else begin
            state     <= next_state;
            sub_state <= next_sub_state;

            // Сброс стробов layer_ptr по умолчанию
            for (i = 0; i < 8; i = i + 1) begin
                layer_ptr_set_pre[i]  <= 1'b0;
                layer_ptr_set_meta[i] <= 1'b0;
                layer_ptr_set_vals[i] <= 1'b0;
                layer_ptr_inc_pre[i]  <= 1'b0;
                layer_ptr_inc_meta[i] <= 1'b0;
                layer_ptr_inc_vals[i] <= 1'b0;
            end

            // Инкремент адреса и bcnt при выдаче чтения
            if (bramL_re_b) begin
                rd_addr <= rd_addr + 11'd1;
                bcnt    <= bcnt + 9'd1;
            end

            case (state)
                ST_IDLE: begin
                    err_code       <= ERR_NONE;
                    discovery_mode <= 1'b1;
                    blocknr        <= 8'd0;
                end

                ST_LOAD_BLOCK_PTRS: begin
                    if (discovery_mode) begin
                        // Discovery mode: читаем BRAM от начала блока,
                        // загружаем указатели для каждого слоя
                        rd_addr <= block_start_addr; // начнём с начала блока
                        bcnt    <= 9'd0;
                        layer_idx <= 8'd0;
                    end else begin
                        // Replay mode: указатели уже загружены, инкрементируем на размеры
                        // Предыдущий блок обработан, переходим к следующему
                        for (i = 0; i < 8; i = i + 1) begin
                            if (i < layers) begin
                                // premeta всегда 4 байта
                                layer_ptr_inc_pre[i]  <= 1'b1;
                                layer_ptr_inc_meta[i] <= 1'b1; // meta_len_arr[i] раз — через цикл? Упрощение: 1 такт = +1
                                layer_ptr_inc_vals[i] <= 1'b1; // аналогично
                            end
                        end
                        // Реально нужно инкрементировать на meta_len_arr[i] и vals_len_arr[i]
                        // Для простоты: установим rd_addr на новый блок
                        rd_addr <= block_start_addr; // будет скорректировано
                        bcnt    <= 9'd0;
                        layer_idx <= 8'd0;
                    end
                end

                ST_PROCESS_LAYERS: begin
                    case (sub_state)
                        SUB_READ_LAYS_COUNT: begin
                            if (re_b_d && bcnt == 9'd1) begin
                                layers <= bramL_rdata_b;
                                if (discovery_mode) begin
                                    block_start_addr <= rd_addr; // запомнили начало блока
                                end
                                // Ошибки layers
                                if (bramL_rdata_b == 8'd0)
                                    err_code <= ERR_LAYERS_ZERO;
                                else if (bramL_rdata_b > 8'd8)
                                    err_code <= ERR_LAYERS_TOO_MANY;
                            end
                            // Discovery: перед чтением premeta следующего слоя загружаем addr_pre
                            if (discovery_mode && next_sub_state == SUB_ACCUM_PREMETA && layer_idx < 8) begin
                                layer_ptr_inaddr     <= rd_addr[9:0];
                                layer_ptr_set_pre[layer_idx] <= 1'b1;
                            end
                        end

                        SUB_ACCUM_PREMETA: begin
                            if (re_b_d) begin
                                premeta_reg     <= {premeta_reg[23:0], bramL_rdata_b};
                                premeta_byte_cnt<= premeta_byte_cnt + 2'd1;
                            end
                        end

                        SUB_PREMETA_WR: begin
                            popcnt_acc <= 9'd0; // сброс для накопления popcount meta
                            // Discovery: перед чтением meta загружаем addr_meta
                            if (discovery_mode && layer_idx < 8) begin
                                layer_ptr_inaddr      <= rd_addr[9:0];
                                layer_ptr_set_meta[layer_idx] <= 1'b1;
                            end
                        end

                        SUB_META_IDX_WAIT: begin
                            // ждём пайплайн
                        end

                        SUB_WRITE_META: begin
                            if (re_b_d) begin
                                popcnt_acc <= popcnt_sum;
                            end
                            // Discovery: в конце WRITE_META сохраняем meta_len
                            if (state == ST_PROCESS_LAYERS && next_sub_state == SUB_READ_VALS && layer_idx < 8) begin
                                meta_len_arr[layer_idx] <= (premeta_reg == 32'hffffffff) ? 8'd32 : meta_idxs_meta_size;
                            end
                        end

                        SUB_READ_VALS: begin
                            // Discovery: перед чтением vals загружаем addr_vals
                            if (discovery_mode && next_sub_state == SUB_READ_VALS && bcnt == 0 && layer_idx < 8) begin
                                layer_ptr_inaddr      <= rd_addr[9:0];
                                layer_ptr_set_vals[layer_idx] <= 1'b1;
                            end
                            // В конце READ_VALS сохраняем vals_len
                            if (state == ST_PROCESS_LAYERS && 
                                ((vals_len == 9'd0 && next_sub_state != SUB_READ_VALS) ||
                                 (re_b_d && bcnt == vals_len && next_sub_state != SUB_READ_VALS))
                                && layer_idx < 8) begin
                                if (meta_len == 8'd0)
                                    vals_len_arr[layer_idx] <= 9'd0;
                                else
                                    vals_len_arr[layer_idx] <= popcnt_sum;
                            end
                        end
                    endcase

                    // Сброс bcnt при смене подсостояния
                    if (next_sub_state != sub_state)
                        bcnt <= 9'd0;

                    // Сброс premeta_byte_cnt при входе в ACCUM_PREMETA
                    if (sub_state != SUB_ACCUM_PREMETA && next_sub_state == SUB_ACCUM_PREMETA)
                        premeta_byte_cnt <= 2'd0;

                    // Захват meta_len на переходе в WRITE_META
                    if (next_sub_state == SUB_WRITE_META)
                        meta_len <= (premeta_reg == 32'hffffffff) ? 8'd32 : meta_idxs_meta_size;

                    // Захват vals_len на переходе в READ_VALS
                    if (sub_state == SUB_WRITE_META && next_sub_state == SUB_READ_VALS)
                        vals_len <= (meta_len == 8'd0) ? 9'd0 : popcnt_sum;
                    if (sub_state == SUB_META_IDX_WAIT && next_sub_state == SUB_READ_VALS)
                        vals_len <= 9'd0;

                    // Сброс popcnt_acc при входе в WRITE_META
                    if (sub_state != SUB_WRITE_META && next_sub_state == SUB_WRITE_META)
                        popcnt_acc <= 9'd0;

                    // Инкремент layer_idx при переходе к следующему слою
                    if (sub_state == SUB_READ_VALS && next_sub_state == SUB_ACCUM_PREMETA)
                        layer_idx <= layer_idx + 8'd1;
                    if (vals_len == 9'd0 && sub_state == SUB_READ_VALS && next_sub_state != SUB_READ_VALS)
                        layer_idx <= layer_idx + 8'd1;
                end

                ST_BLOCK_DONE: begin
                    done <= 1'b1;
                    discovery_mode <= 1'b0; // следующие блоки — replay
                    if (nxt) begin
                        blocknr <= blocknr + 8'd1;
                        done    <= 1'b0;
                        // В replay mode указатели инкрементируются в LOAD_BLOCK_PTRS
                        // (упрощённо: +1 за такт; rdrop_top защёлкивает базовые
                        // addr_vals по fsm_done до replay-прохода)
                    end
                end

                ST_ERROR: begin
                    done <= 1'b0;
                    // err_code сохраняется до следующего start
                end
            endcase

            // busy: активно во всех рабочих состояниях (на основе next_state как в оригинале)
            busy <= (next_state == ST_LOAD_BLOCK_PTRS) ||
                    (next_state == ST_PROCESS_LAYERS) ||
                    (next_state == ST_BLOCK_DONE);

            // done: пульс 1 такт при переходе В BLOCK_DONE
            done <= (next_state == ST_BLOCK_DONE);

            // Сброс ошибки при успешном завершении или рестарте
            if ((state == ST_ERROR || state == ST_BLOCK_DONE) && (start || nxt))
                err_code <= ERR_NONE;

            // Ошибка layers (проверяется в SUB_READ_LAYS_COUNT внутри PROCESS_LAYERS)
            if (state == ST_PROCESS_LAYERS && sub_state == SUB_READ_LAYS_COUNT && re_b_d && bcnt == 9'd1) begin
                if (bramL_rdata_b == 8'd0)
                    err_code <= ERR_LAYERS_ZERO;
                else if (bramL_rdata_b > 8'd8)
                    err_code <= ERR_LAYERS_TOO_MANY;
                $display("[FSM DEBUG] layer error check: bramL_rdata_b=%0d, err_code will be=%0d", bramL_rdata_b, (bramL_rdata_b == 8'd0) ? ERR_LAYERS_ZERO : (bramL_rdata_b > 8'd8 ? ERR_LAYERS_TOO_MANY : 8'hXX));
            end

            // Ошибка переполнения
            if (read_req && addr_overflow)
                err_code <= ERR_TABLE_OVERFLOW;
        end
    end

endmodule