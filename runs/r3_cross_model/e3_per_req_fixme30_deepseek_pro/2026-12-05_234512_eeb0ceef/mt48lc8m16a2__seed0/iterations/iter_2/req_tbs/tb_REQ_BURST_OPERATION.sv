module tb_REQ_BURST_OPERATION;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Testbench control
    reg [DATA_BITS-1:0] tb_dq_out;
    reg                 tb_dq_oe;
    assign Dq = tb_dq_oe ? tb_dq_out : {DATA_BITS{1'bz}};

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_ACTIVE           = 4'b0011;
    localparam CMD_READ             = 4'b0101;
    localparam CMD_WRITE            = 4'b0100;
    localparam CMD_PRECHARGE        = 4'b0010;
    localparam CMD_AUTO_REFRESH     = 4'b0001;
    localparam CMD_LOAD_MODE_REG    = 4'b0000;
    localparam CMD_NOP              = 4'b0111;

    // Mode register encoding
    localparam MODE_BURST_LEN_1     = 3'b000;
    localparam MODE_BURST_LEN_2     = 3'b001;
    localparam MODE_BURST_LEN_4     = 3'b010;
    localparam MODE_BURST_LEN_8     = 3'b011;
    localparam MODE_BURST_TYPE_SEQ  = 1'b0;
    localparam MODE_BURST_TYPE_INT  = 1'b1;
    localparam MODE_CAS_LAT_2       = 3'b010;
    localparam MODE_CAS_LAT_3       = 3'b011;

    // Timing parameters (in clock cycles at 10ns period)
    localparam T_RP   = 2;   // 20ns
    localparam T_RCD  = 2;   // 20ns
    localparam T_MRD  = 2;   // 2 cycles minimum
    localparam T_RAS  = 5;   // 44ns -> 5 cycles
    localparam T_RC   = 7;   // 66ns -> 7 cycles
    localparam T_WR   = 2;   // 15ns -> 2 cycles

    // Expected memory model
    reg [DATA_BITS-1:0] exp_mem [0:3][0:MEM_SIZES-1];

    // Helper tasks
    task automatic send_cmd;
        input [3:0] cmd;
        input [ADDR_BITS-1:0] addr_val;
        input [1:0] ba_val;
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr_val;
            Ba   = ba_val;
        end
    endtask

    task automatic nop;
        begin
            send_cmd(CMD_NOP, 0, 0);
        end
    endtask

    task automatic wait_cycles;
        input integer n;
        integer c;
        begin
            for (c = 0; c < n; c = c + 1) begin
                @(posedge Clk);
                nop();
            end
        end
    endtask

    task automatic precharge_all;
        begin
            // Issue precharge all command (A10 = 1)
            send_cmd(CMD_PRECHARGE, {1'b1, {(ADDR_BITS-1){1'b0}}}, 0);
            @(posedge Clk);
            nop();
            // Wait tRP after precharge before next command
            wait_cycles(T_RP);
        end
    endtask

    task automatic load_mode_reg;
        input [2:0] burst_len;
        input       burst_type;
        input [2:0] cas_lat;
        reg [ADDR_BITS-1:0] mode_val;
        begin
            mode_val = {3'b0, 1'b0, 2'b00, burst_len, burst_type, 2'b00, cas_lat, 1'b0};
            send_cmd(CMD_LOAD_MODE_REG, mode_val, 0);
            @(posedge Clk);
            nop();
            wait_cycles(T_MRD);
        end
    endtask

    task automatic activate;
        input [ADDR_BITS-1:0] row;
        input [1:0] bank;
        begin
            send_cmd(CMD_ACTIVE, row, bank);
            @(posedge Clk);
            nop();
            wait_cycles(T_RCD);
        end
    endtask

    task automatic write_cmd;
        input [ADDR_BITS-1:0] col;
        input [1:0] bank;
        input auto_precharge;
        begin
            send_cmd(CMD_WRITE, {auto_precharge, 2'b00, col[COL_BITS-1:0]}, bank);
        end
    endtask

    task automatic read_cmd;
        input [ADDR_BITS-1:0] col;
        input [1:0] bank;
        input auto_precharge;
        begin
            send_cmd(CMD_READ, {auto_precharge, 2'b00, col[COL_BITS-1:0]}, bank);
        end
    endtask

    task automatic write_data;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm_val;
        begin
            tb_dq_oe  = 1'b1;
            tb_dq_out = data;
            Dqm       = dqm_val;
            @(posedge Clk);
            tb_dq_oe  = 1'b0;
            Dqm       = 2'b00;
        end
    endtask

    task automatic read_data;
        output [DATA_BITS-1:0] data;
        input  [1:0] dqm_val;
        begin
            Dqm = dqm_val;
            @(posedge Clk);
            data = Dq;
            Dqm = 2'b00;
        end
    endtask

    // Compute interleaved address
    function automatic [COL_BITS-1:0] interleaved_addr;
        input [COL_BITS-1:0] base;
        input [2:0] burst_len_enc;
        input [2:0] cnt;
        reg [COL_BITS-1:0] result;
        begin
            case (burst_len_enc)
                MODE_BURST_LEN_2: begin
                    result = {base[COL_BITS-1:1], base[0] ^ cnt[0]};
                end
                MODE_BURST_LEN_4: begin
                    result = {base[COL_BITS-1:2], base[1] ^ cnt[1], base[0] ^ cnt[0]};
                end
                MODE_BURST_LEN_8: begin
                    result = {base[COL_BITS-1:3], base[2] ^ cnt[2], base[1] ^ cnt[1], base[0] ^ cnt[0]};
                end
                default: begin
                    result = base;
                end
            endcase
            interleaved_addr = result;
        end
    endfunction

    // Compute sequential address
    function automatic [COL_BITS-1:0] sequential_addr;
        input [COL_BITS-1:0] base;
        input [2:0] cnt;
        begin
            sequential_addr = base + cnt;
        end
    endfunction

    // Get burst length from encoding
    function automatic integer burst_len_from_enc;
        input [2:0] enc;
        begin
            case (enc)
                MODE_BURST_LEN_1: burst_len_from_enc = 1;
                MODE_BURST_LEN_2: burst_len_from_enc = 2;
                MODE_BURST_LEN_4: burst_len_from_enc = 4;
                MODE_BURST_LEN_8: burst_len_from_enc = 8;
                default:          burst_len_from_enc = 1;
            endcase
        end
    endfunction

    // Main test sequence
    integer i, j, k;
    reg [DATA_BITS-1:0] read_val;
    reg [COL_BITS-1:0]  col_addr;
    reg [COL_BITS-1:0]  exp_col;
    reg [ADDR_BITS-1:0] row_addr;
    reg [1:0]           bank;
    reg [2:0]           burst_enc;
    reg                 burst_type;
    reg [DATA_BITS-1:0] write_data_val;
    reg [DATA_BITS-1:0] exp_data;
    integer             burst_len;

    initial begin
        // Initialize
        Clk = 0;
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Addr = 0;
        Ba = 0;
        Dqm = 2'b00;
        tb_dq_oe = 1'b0;
        tb_dq_out = 0;

        // Initialize expected memory
        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j <= MEM_SIZES; j = j + 1) begin
                exp_mem[i][j] = 16'h0000;
            end
        end

        // Power-up initialization sequence
        // Apply NOPs with CKE high to allow DUT to stabilize
        @(posedge Clk);
        Cke = 1'b1;
        wait_cycles(10);

        // Precharge all banks (this also ensures all banks are in precharged state)
        precharge_all();

        // Issue two auto-refresh commands with proper timing
        // After precharge_all, banks are precharged, so auto-refresh is valid
        send_cmd(CMD_AUTO_REFRESH, 0, 0);
        @(posedge Clk);
        nop();
        wait_cycles(T_RC);

        send_cmd(CMD_AUTO_REFRESH, 0, 0);
        @(posedge Clk);
        nop();
        wait_cycles(T_RC);

        // Load mode register with burst length 1, sequential, CAS latency 2
        load_mode_reg(MODE_BURST_LEN_1, MODE_BURST_TYPE_SEQ, MODE_CAS_LAT_2);

        // Test scenarios
        test_read_burst_length_1();
        test_write_burst_length_1();
        test_burst_counter_at_1();

        load_mode_reg(MODE_BURST_LEN_2, MODE_BURST_TYPE_SEQ, MODE_CAS_LAT_2);
        test_read_burst_length_2();
        test_write_burst_length_2();
        test_burst_counter_at_2();

        load_mode_reg(MODE_BURST_LEN_4, MODE_BURST_TYPE_SEQ, MODE_CAS_LAT_2);
        test_read_burst_length_4();
        test_write_burst_length_4();
        test_burst_counter_at_4();

        load_mode_reg(MODE_BURST_LEN_8, MODE_BURST_TYPE_SEQ, MODE_CAS_LAT_2);
        test_read_burst_length_8();
        test_write_burst_length_8();
        test_burst_counter_at_8();

        load_mode_reg(MODE_BURST_LEN_4, MODE_BURST_TYPE_SEQ, MODE_CAS_LAT_2);
        test_sequential_burst();
        test_sequential_write_burst();

        load_mode_reg(MODE_BURST_LEN_4, MODE_BURST_TYPE_INT, MODE_CAS_LAT_2);
        test_interleaved_burst();
        test_interleaved_write_burst();

        load_mode_reg(MODE_BURST_LEN_1, MODE_BURST_TYPE_SEQ, MODE_CAS_LAT_2);
        test_write_burst_single_location();

        $display("PASS: [REQ_BURST_OPERATION]");
        $finish;
    end

    // Test: read_burst_length_1
    task automatic test_read_burst_length_1;
        begin
            row_addr = 12'h100;
            bank = 2'b00;
            col_addr = 9'h10;
            burst_enc = MODE_BURST_LEN_1;
            burst_len = burst_len_from_enc(burst_enc);

            // Write expected data to memory
            exp_mem[bank][{row_addr, col_addr}] = 16'hA5A5;

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();
            read_data(read_val, 2'b00);

            if (read_val !== 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] read_burst_length_1: expected 16'hA5A5, got 16'h%04X", read_val);
            end

            // After burst, data bus should be tri-state
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] read_burst_length_1: DQ not tri-state after burst");
            end

            // Wait tRAS before precharge
            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: write_burst_length_1
    task automatic test_write_burst_length_1;
        begin
            row_addr = 12'h101;
            bank = 2'b01;
            col_addr = 9'h20;
            burst_enc = MODE_BURST_LEN_1;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            write_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            write_data(16'hBEEF, 2'b00);
            nop();
            wait_cycles(T_WR);
            // Wait tRAS before precharge
            wait_cycles(T_RAS - 2);
            precharge_all();

            // Verify by reading back
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();
            read_data(read_val, 2'b00);

            if (read_val !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] write_burst_length_1: expected 16'hBEEF, got 16'h%04X", read_val);
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: burst_counter_at_1
    task automatic test_burst_counter_at_1;
        begin
            row_addr = 12'h102;
            bank = 2'b10;
            col_addr = 9'h30;
            burst_enc = MODE_BURST_LEN_1;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();
            read_data(read_val, 2'b00);

            // After burst, data bus should be tri-state
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] burst_counter_at_1: DQ not tri-state after burst");
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: read_burst_length_2
    task automatic test_read_burst_length_2;
        begin
            row_addr = 12'h200;
            bank = 2'b00;
            col_addr = 9'h00;
            burst_enc = MODE_BURST_LEN_2;
            burst_len = burst_len_from_enc(burst_enc);

            // Write expected data
            for (i = 0; i < burst_len; i = i + 1) begin
                exp_mem[bank][{row_addr, col_addr + i[COL_BITS-1:0]}] = 16'h1000 + i;
            end

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_data = 16'h1000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] read_burst_length_2: index %0d expected 16'h%04X, got 16'h%04X", i, exp_data, read_val);
                end
            end

            // After burst, data bus should be tri-state
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] read_burst_length_2: DQ not tri-state after burst");
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: write_burst_length_2
    task automatic test_write_burst_length_2;
        begin
            row_addr = 12'h201;
            bank = 2'b01;
            col_addr = 9'h10;
            burst_enc = MODE_BURST_LEN_2;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            write_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);

            for (i = 0; i < burst_len; i = i + 1) begin
                write_data(16'h2000 + i, 2'b00);
                exp_mem[bank][{row_addr, col_addr + i[COL_BITS-1:0]}] = 16'h2000 + i;
            end

            nop();
            wait_cycles(T_WR);
            wait_cycles(T_RAS - 2);
            precharge_all();

            // Verify by reading back
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_data = 16'h2000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] write_burst_length_2: index %0d expected 16'h%04X, got 16'h%04X", i, exp_data, read_val);
                end
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: burst_counter_at_2
    task automatic test_burst_counter_at_2;
        begin
            row_addr = 12'h202;
            bank = 2'b10;
            col_addr = 9'h20;
            burst_enc = MODE_BURST_LEN_2;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
            end

            // After burst, data bus should be tri-state
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] burst_counter_at_2: DQ not tri-state after burst");
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: read_burst_length_4
    task automatic test_read_burst_length_4;
        begin
            row_addr = 12'h300;
            bank = 2'b00;
            col_addr = 9'h00;
            burst_enc = MODE_BURST_LEN_4;
            burst_len = burst_len_from_enc(burst_enc);

            // Write expected data
            for (i = 0; i < burst_len; i = i + 1) begin
                exp_mem[bank][{row_addr, col_addr + i[COL_BITS-1:0]}] = 16'h3000 + i;
            end

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_data = 16'h3000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] read_burst_length_4: index %0d expected 16'h%04X, got 16'h%04X", i, exp_data, read_val);
                end
            end

            // After burst, data bus should be tri-state
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] read_burst_length_4: DQ not tri-state after burst");
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: write_burst_length_4
    task automatic test_write_burst_length_4;
        begin
            row_addr = 12'h301;
            bank = 2'b01;
            col_addr = 9'h10;
            burst_enc = MODE_BURST_LEN_4;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            write_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);

            for (i = 0; i < burst_len; i = i + 1) begin
                write_data(16'h4000 + i, 2'b00);
                exp_mem[bank][{row_addr, col_addr + i[COL_BITS-1:0]}] = 16'h4000 + i;
            end

            nop();
            wait_cycles(T_WR);
            wait_cycles(T_RAS - 2);
            precharge_all();

            // Verify by reading back
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_data = 16'h4000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] write_burst_length_4: index %0d expected 16'h%04X, got 16'h%04X", i, exp_data, read_val);
                end
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: burst_counter_at_4
    task automatic test_burst_counter_at_4;
        begin
            row_addr = 12'h302;
            bank = 2'b10;
            col_addr = 9'h20;
            burst_enc = MODE_BURST_LEN_4;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
            end

            // After burst, data bus should be tri-state
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] burst_counter_at_4: DQ not tri-state after burst");
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: read_burst_length_8
    task automatic test_read_burst_length_8;
        begin
            row_addr = 12'h400;
            bank = 2'b00;
            col_addr = 9'h00;
            burst_enc = MODE_BURST_LEN_8;
            burst_len = burst_len_from_enc(burst_enc);

            // Write expected data
            for (i = 0; i < burst_len; i = i + 1) begin
                exp_mem[bank][{row_addr, col_addr + i[COL_BITS-1:0]}] = 16'h5000 + i;
            end

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_data = 16'h5000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] read_burst_length_8: index %0d expected 16'h%04X, got 16'h%04X", i, exp_data, read_val);
                end
            end

            // After burst, data bus should be tri-state
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] read_burst_length_8: DQ not tri-state after burst");
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: write_burst_length_8
    task automatic test_write_burst_length_8;
        begin
            row_addr = 12'h401;
            bank = 2'b01;
            col_addr = 9'h10;
            burst_enc = MODE_BURST_LEN_8;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            write_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);

            for (i = 0; i < burst_len; i = i + 1) begin
                write_data(16'h6000 + i, 2'b00);
                exp_mem[bank][{row_addr, col_addr + i[COL_BITS-1:0]}] = 16'h6000 + i;
            end

            nop();
            wait_cycles(T_WR);
            wait_cycles(T_RAS - 2);
            precharge_all();

            // Verify by reading back
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_data = 16'h6000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] write_burst_length_8: index %0d expected 16'h%04X, got 16'h%04X", i, exp_data, read_val);
                end
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: burst_counter_at_8
    task automatic test_burst_counter_at_8;
        begin
            row_addr = 12'h402;
            bank = 2'b10;
            col_addr = 9'h20;
            burst_enc = MODE_BURST_LEN_8;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
            end

            // After burst, data bus should be tri-state
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] burst_counter_at_8: DQ not tri-state after burst");
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: sequential_burst (read)
    task automatic test_sequential_burst;
        begin
            row_addr = 12'h500;
            bank = 2'b00;
            col_addr = 9'h04;
            burst_enc = MODE_BURST_LEN_4;
            burst_len = burst_len_from_enc(burst_enc);

            // Write expected data
            for (i = 0; i < burst_len; i = i + 1) begin
                exp_mem[bank][{row_addr, col_addr + i[COL_BITS-1:0]}] = 16'h7000 + i;
            end

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_col = sequential_addr(col_addr, i[2:0]);
                exp_data = 16'h7000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] sequential_burst: index %0d expected 16'h%04X at col 0x%03X, got 16'h%04X", i, exp_data, exp_col, read_val);
                end
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: sequential_write_burst
    task automatic test_sequential_write_burst;
        begin
            row_addr = 12'h501;
            bank = 2'b01;
            col_addr = 9'h08;
            burst_enc = MODE_BURST_LEN_4;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            write_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);

            for (i = 0; i < burst_len; i = i + 1) begin
                write_data_val = 16'h8000 + i;
                write_data(write_data_val, 2'b00);
                exp_col = sequential_addr(col_addr, i[2:0]);
                exp_mem[bank][{row_addr, exp_col}] = write_data_val;
            end

            nop();
            wait_cycles(T_WR);
            wait_cycles(T_RAS - 2);
            precharge_all();

            // Verify by reading back
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_col = sequential_addr(col_addr, i[2:0]);
                exp_data = 16'h8000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] sequential_write_burst: index %0d expected 16'h%04X at col 0x%03X, got 16'h%04X", i, exp_data, exp_col, read_val);
                end
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: interleaved_burst (read)
    task automatic test_interleaved_burst;
        begin
            row_addr = 12'h600;
            bank = 2'b00;
            col_addr = 9'h04;
            burst_enc = MODE_BURST_LEN_4;
            burst_len = burst_len_from_enc(burst_enc);

            // Write expected data at interleaved addresses
            for (i = 0; i < burst_len; i = i + 1) begin
                exp_col = interleaved_addr(col_addr, burst_enc, i[2:0]);
                exp_mem[bank][{row_addr, exp_col}] = 16'h9000 + i;
            end

            precharge_all();
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_col = interleaved_addr(col_addr, burst_enc, i[2:0]);
                exp_data = 16'h9000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] interleaved_burst: index %0d expected 16'h%04X at col 0x%03X, got 16'h%04X", i, exp_data, exp_col, read_val);
                end
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: interleaved_write_burst
    task automatic test_interleaved_write_burst;
        begin
            row_addr = 12'h601;
            bank = 2'b01;
            col_addr = 9'h08;
            burst_enc = MODE_BURST_LEN_4;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            write_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);

            for (i = 0; i < burst_len; i = i + 1) begin
                write_data_val = 16'hA000 + i;
                write_data(write_data_val, 2'b00);
                exp_col = interleaved_addr(col_addr, burst_enc, i[2:0]);
                exp_mem[bank][{row_addr, exp_col}] = write_data_val;
            end

            nop();
            wait_cycles(T_WR);
            wait_cycles(T_RAS - 2);
            precharge_all();

            // Verify by reading back
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();

            for (i = 0; i < burst_len; i = i + 1) begin
                read_data(read_val, 2'b00);
                exp_col = interleaved_addr(col_addr, burst_enc, i[2:0]);
                exp_data = 16'hA000 + i;
                if (read_val !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] interleaved_write_burst: index %0d expected 16'h%04X at col 0x%03X, got 16'h%04X", i, exp_data, exp_col, read_val);
                end
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

    // Test: write_burst_single_location
    task automatic test_write_burst_single_location;
        begin
            row_addr = 12'h700;
            bank = 2'b00;
            col_addr = 9'h10;
            burst_enc = MODE_BURST_LEN_1;
            burst_len = burst_len_from_enc(burst_enc);

            precharge_all();
            activate(row_addr, bank);
            write_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            write_data(16'hBEEF, 2'b00);
            exp_mem[bank][{row_addr, col_addr}] = 16'hBEEF;
            nop();
            wait_cycles(T_WR);
            wait_cycles(T_RAS - 2);
            precharge_all();

            // Verify
            activate(row_addr, bank);
            read_cmd({1'b0, 2'b00, col_addr}, bank, 1'b0);
            nop();
            nop();
            read_data(read_val, 2'b00);

            if (read_val !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] write_burst_single_location: expected 16'hBEEF, got 16'h%04X", read_val);
            end

            wait_cycles(T_RAS - 2);
            precharge_all();
        end
    endtask

endmodule
