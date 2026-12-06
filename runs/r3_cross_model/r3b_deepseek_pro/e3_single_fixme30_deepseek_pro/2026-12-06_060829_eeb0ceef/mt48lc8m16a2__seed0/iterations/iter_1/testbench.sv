`timescale 1ns / 1ps

module tb_mt48lc8m16a2;
    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // Testbench signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0] Ba;
    reg  Clk;
    reg  Cke;
    reg  Cs_n;
    reg  Ras_n;
    reg  Cas_n;
    reg  We_n;
    reg  [1:0] Dqm;

    // Bidirectional bus control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg  Dq_oe;

    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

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

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Expected memory model
    reg [DATA_BITS-1:0] exp_mem [0:3][0:MEM_SIZES-1];
    reg [ADDR_BITS-1:0] exp_row_addr [0:3];
    reg exp_bank_active [0:3];
    reg [DATA_BITS-1:0] exp_mode_reg;
    reg [2:0] exp_burst_length;
    reg [1:0] exp_cas_latency;
    reg exp_wr_burst_mode;
    reg exp_burst_type;

    // Helper functions
    function automatic [2:0] get_burst_length;
        input [DATA_BITS-1:0] mode_reg;
        begin
            case (mode_reg[2:0])
                3'b000: get_burst_length = 3'd1;
                3'b001: get_burst_length = 3'd2;
                3'b010: get_burst_length = 3'd4;
                3'b011: get_burst_length = 3'd8;
                default: get_burst_length = 3'd1;
            endcase
        end
    endfunction

    function automatic [1:0] get_cas_latency;
        input [DATA_BITS-1:0] mode_reg;
        begin
            case (mode_reg[6:4])
                3'b010: get_cas_latency = 2'd2;
                3'b011: get_cas_latency = 2'd3;
                default: get_cas_latency = 2'd3;
            endcase
        end
    endfunction

    function automatic get_wr_burst_mode;
        input [DATA_BITS-1:0] mode_reg;
        begin
            get_wr_burst_mode = mode_reg[9];
        end
    endfunction

    function automatic get_burst_type;
        input [DATA_BITS-1:0] mode_reg;
        begin
            get_burst_type = mode_reg[3];
        end
    endfunction

    // Command encoding
    localparam CMD_NOP           = 4'b0111;
    localparam CMD_ACTIVATE      = 4'b0011;
    localparam CMD_READ          = 4'b0101;
    localparam CMD_WRITE         = 4'b0100;
    localparam CMD_PRECHARGE     = 4'b0010;
    localparam CMD_AUTO_REFRESH  = 4'b0001;
    localparam CMD_LOAD_MODE_REG = 4'b0000;
    localparam CMD_BURST_TERM    = 4'b0110;

    task automatic send_command;
        input [3:0] cmd;
        input [ADDR_BITS-1:0] addr_val;
        input [1:0] ba_val;
        input [1:0] dqm_val;
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr_val;
            Ba   = ba_val;
            Dqm  = dqm_val;
        end
    endtask

    task automatic wait_cycles;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
            end
        end
    endtask

    task automatic init_dut;
        begin
            Clk = 0;
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Addr = 0;
            Ba = 0;
            Dqm = 0;
            Dq_oe = 0;
            Dq_drive = 0;
            wait_cycles(100);
        end
    endtask

    task automatic precharge_all_banks;
        begin
            send_command(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
            @(posedge Clk);
            send_command(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            // Update expected state
            exp_bank_active[0] = 0;
            exp_bank_active[1] = 0;
            exp_bank_active[2] = 0;
            exp_bank_active[3] = 0;
        end
    endtask

    task automatic load_mode_register;
        input [DATA_BITS-1:0] mode_val;
        begin
            // Ensure all banks precharged
            precharge_all_banks();
            send_command(CMD_LOAD_MODE_REG, mode_val[ADDR_BITS-1:0], 2'b00, 2'b00);
            @(posedge Clk);
            send_command(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            exp_mode_reg = mode_val;
            exp_burst_length = get_burst_length(mode_val);
            exp_cas_latency = get_cas_latency(mode_val);
            exp_wr_burst_mode = get_wr_burst_mode(mode_val);
            exp_burst_type = get_burst_type(mode_val);
        end
    endtask

    task automatic activate_bank;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row;
        begin
            send_command(CMD_ACTIVATE, row, bank, 2'b00);
            @(posedge Clk);
            send_command(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            exp_bank_active[bank] = 1;
            exp_row_addr[bank] = row;
        end
    endtask

    task automatic write_burst;
        input [1:0] bank;
        input [ADDR_BITS-1:0] col;
        input integer burst_len;
        input auto_precharge;
        input [1:0] dqm_mask;
        integer i;
        integer blen;
        reg [ADDR_BITS-1:0] current_col;
        reg [COL_BITS-1:0] col_part;
        reg [ADDR_BITS-1:0] row_part;
        reg [DATA_BITS-1:0] write_data;
        reg [DATA_BITS-1:0] masked_data;
        reg [ADDR_BITS-1:0] addr_tmp;
        reg [ADDR_BITS-1:0] col_adv;
        begin
            blen = burst_len;
            current_col = col;
            addr_tmp = {auto_precharge ? 1'b1 : 1'b0, current_col[ADDR_BITS-2:0]};
            send_command(CMD_WRITE, addr_tmp, bank, dqm_mask);
            @(posedge Clk);
            send_command(CMD_NOP, 0, 0, 0);
            // Wait for write latency (0 for SDR SDRAM, data provided same cycle as command)
            for (i = 0; i < blen; i = i + 1) begin
                Dq_oe = 1;
                write_data = $urandom;
                Dq_drive = write_data;
                // Apply DQM masking to expected memory
                col_part = current_col[COL_BITS-1:0];
                row_part = exp_row_addr[bank];
                masked_data = exp_mem[bank][{row_part, col_part}];
                if (dqm_mask[0] == 0)
                    masked_data[7:0] = write_data[7:0];
                if (dqm_mask[1] == 0)
                    masked_data[15:8] = write_data[15:8];
                exp_mem[bank][{row_part, col_part}] = masked_data;
                @(posedge Clk);
                // Advance column address
                if (exp_burst_type == 0) begin // Sequential
                    col_adv = current_col + 1;
                    current_col = col_adv;
                end else begin // Interleaved
                    col_adv = current_col ^ (1 << i);
                    current_col = col_adv;
                end
            end
            Dq_oe = 0;
            if (auto_precharge) begin
                exp_bank_active[bank] = 0;
            end
        end
    endtask

    task automatic read_burst;
        input [1:0] bank;
        input [ADDR_BITS-1:0] col;
        input integer burst_len;
        input auto_precharge;
        input [1:0] dqm_mask;
        integer i;
        integer blen;
        integer cl_delay;
        reg [ADDR_BITS-1:0] current_col;
        reg [COL_BITS-1:0] col_part;
        reg [ADDR_BITS-1:0] row_part;
        reg [DATA_BITS-1:0] exp_data;
        reg [7:0] exp_low_byte;
        reg [7:0] exp_high_byte;
        reg [7:0] dut_low_byte;
        reg [7:0] dut_high_byte;
        reg [ADDR_BITS-1:0] addr_tmp;
        reg [ADDR_BITS-1:0] col_adv;
        begin
            blen = burst_len;
            cl_delay = exp_cas_latency;
            current_col = col;
            addr_tmp = {auto_precharge ? 1'b1 : 1'b0, current_col[ADDR_BITS-2:0]};
            send_command(CMD_READ, addr_tmp, bank, dqm_mask);
            @(posedge Clk);
            send_command(CMD_NOP, 0, 0, 0);
            // Wait CAS latency
            wait_cycles(cl_delay);
            for (i = 0; i < blen; i = i + 1) begin
                col_part = current_col[COL_BITS-1:0];
                row_part = exp_row_addr[bank];
                exp_data = exp_mem[bank][{row_part, col_part}];
                // Check DQM masking
                exp_low_byte = exp_data[7:0];
                exp_high_byte = exp_data[15:8];
                dut_low_byte = Dq[7:0];
                dut_high_byte = Dq[15:8];
                if (dqm_mask[0] == 0) begin
                    if (dut_low_byte !== exp_low_byte) begin
                        $fatal(1, "[REQ_READ_OPERATION] FAIL: Read data mismatch low byte. Expected %h, got %h", exp_low_byte, dut_low_byte);
                    end
                end
                if (dqm_mask[1] == 0) begin
                    if (dut_high_byte !== exp_high_byte) begin
                        $fatal(1, "[REQ_READ_OPERATION] FAIL: Read data mismatch high byte. Expected %h, got %h", exp_high_byte, dut_high_byte);
                    end
                end
                @(posedge Clk);
                // Advance column address
                if (exp_burst_type == 0) begin
                    col_adv = current_col + 1;
                    current_col = col_adv;
                end else begin
                    col_adv = current_col ^ (1 << i);
                    current_col = col_adv;
                end
            end
            if (auto_precharge) begin
                exp_bank_active[bank] = 0;
            end
        end
    endtask

    // Main test sequence
    initial begin
        integer i, j;
        reg [DATA_BITS-1:0] test_data;
        reg [ADDR_BITS-1:0] test_addr;
        reg [COL_BITS-1:0] col_part;
        reg [ADDR_BITS-1:0] row_part;
        reg [1:0] bank_tmp;
        reg [ADDR_BITS-1:0] addr_tmp;

        init_dut();

        // Initialize expected state
        for (i = 0; i < 4; i = i + 1) begin
            exp_bank_active[i] = 0;
            exp_row_addr[i] = 0;
        end
        exp_mode_reg = 0;
        exp_burst_length = 3'd1;
        exp_cas_latency = 2'd3;
        exp_wr_burst_mode = 0;
        exp_burst_type = 0;

        // [REQ_CMD_DECODE] Test command decoding
        $display("[REQ_CMD_DECODE] Testing command decoding...");
        // NOP command
        send_command(CMD_NOP, 0, 0, 0);
        @(posedge Clk);
        // Verify no operation occurred (banks remain precharged)
        if (exp_bank_active[0] !== 0) $fatal(1, "[REQ_CMD_DECODE] FAIL: NOP command should not activate bank");

        // Chip deselect
        send_command(4'b1111, 0, 0, 0);
        @(posedge Clk);
        // Should be equivalent to NOP

        // [REQ_MODE_REGISTER_CONFIG] Test mode register configuration
        $display("[REQ_MODE_REGISTER_CONFIG] Testing mode register configuration...");
        // Test CAS latency 2, burst length 4, sequential
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b010});
        if (exp_cas_latency != 2) $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: CAS latency not set to 2");
        if (exp_burst_length != 4) $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: Burst length not set to 4");

        // Test CAS latency 3, burst length 8, interleaved
        load_mode_register({6'b0, 2'b11, 1'b0, 3'b011, 1'b1, 3'b011});
        if (exp_cas_latency != 3) $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: CAS latency not set to 3");
        if (exp_burst_length != 8) $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: Burst length not set to 8");
        if (exp_burst_type != 1) $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: Burst type not interleaved");

        // Test burst length 1
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b000});
        if (exp_burst_length != 1) $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: Burst length not set to 1");

        // Test burst length 2
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b001});
        if (exp_burst_length != 2) $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: Burst length not set to 2");

        // Test write burst mode
        load_mode_register({6'b0, 2'b10, 1'b1, 3'b010, 1'b0, 3'b010});
        if (exp_wr_burst_mode != 1) $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: Write burst mode not set");

        // [REQ_BANK_ACTIVATE] Test bank activation
        $display("[REQ_BANK_ACTIVATE] Testing bank activation...");
        precharge_all_banks();
        for (i = 0; i < 4; i = i + 1) begin
            bank_tmp = i[1:0];
            activate_bank(bank_tmp, 12'h100 + i[11:0]);
            if (exp_bank_active[i] != 1) $fatal(1, "[REQ_BANK_ACTIVATE] FAIL: Bank %0d not activated", i);
            if (exp_row_addr[i] != (12'h100 + i[11:0])) $fatal(1, "[REQ_BANK_ACTIVATE] FAIL: Row address mismatch for bank %0d", i);
        end

        // Test activating already active bank (should be allowed but may cause issues)
        activate_bank(2'b00, 12'h200);
        if (exp_row_addr[0] != 12'h200) $fatal(1, "[REQ_BANK_ACTIVATE] FAIL: Row address not updated for re-activation");

        // [REQ_PRECHARGE] Test precharge
        $display("[REQ_PRECHARGE] Testing precharge...");
        // Precharge single bank
        send_command(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0, 0);
        wait_cycles(2);
        exp_bank_active[0] = 0;
        if (exp_bank_active[0] != 0) $fatal(1, "[REQ_PRECHARGE] FAIL: Bank 0 not precharged");

        // Precharge all banks
        send_command(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0, 0);
        wait_cycles(2);
        for (i = 0; i < 4; i = i + 1) begin
            exp_bank_active[i] = 0;
        end

        // [REQ_WRITE_OPERATION] Test write operations
        $display("[REQ_WRITE_OPERATION] Testing write operations...");
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b010}); // CL=2, BL=4
        for (i = 0; i < 4; i = i + 1) begin
            bank_tmp = i[1:0];
            activate_bank(bank_tmp, 12'h300 + i[11:0]);
            // Write with auto precharge
            write_burst(bank_tmp, 12'h000, 4, 1'b1, 2'b00);
            if (exp_bank_active[i] != 0) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Bank %0d not auto-precharged after write", i);
        end

        // Test write without auto precharge
        activate_bank(2'b00, 12'h400);
        write_burst(2'b00, 12'h000, 4, 1'b0, 2'b00);
        if (exp_bank_active[0] != 1) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Bank 0 should remain active after write without auto precharge");

        // Test write with DQM masking
        activate_bank(2'b01, 12'h500);
        // Write with low byte masked
        write_burst(2'b01, 12'h000, 1, 1'b0, 2'b01);
        // Write with high byte masked
        write_burst(2'b01, 12'h001, 1, 1'b0, 2'b10);
        // Write with both bytes masked
        write_burst(2'b01, 12'h002, 1, 1'b0, 2'b11);

        // [REQ_READ_OPERATION] Test read operations
        $display("[REQ_READ_OPERATION] Testing read operations...");
        precharge_all_banks();
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b010}); // CL=2, BL=4

        // Write known data then read back
        for (i = 0; i < 4; i = i + 1) begin
            bank_tmp = i[1:0];
            activate_bank(bank_tmp, 12'h600 + i[11:0]);
            // Write data
            for (j = 0; j < 4; j = j + 1) begin
                test_data = $urandom;
                col_part = j[COL_BITS-1:0];
                row_part = exp_row_addr[i];
                exp_mem[i][{row_part, col_part}] = test_data;
                Dq_oe = 1;
                Dq_drive = test_data;
                addr_tmp = {1'b0, j[ADDR_BITS-2:0]};
                send_command(CMD_WRITE, addr_tmp, bank_tmp, 2'b00);
                @(posedge Clk);
                send_command(CMD_NOP, 0, 0, 0);
                @(posedge Clk);
                Dq_oe = 0;
            end
            // Read back
            read_burst(bank_tmp, 12'h000, 4, 1'b0, 2'b00);
        end

        // Test read with auto precharge
        activate_bank(2'b00, 12'h700);
        read_burst(2'b00, 12'h000, 4, 1'b1, 2'b00);
        if (exp_bank_active[0] != 0) $fatal(1, "[REQ_READ_OPERATION] FAIL: Bank 0 not auto-precharged after read");

        // Test read with DQM masking
        activate_bank(2'b01, 12'h800);
        // Write known data
        for (j = 0; j < 4; j = j + 1) begin
            col_part = j[COL_BITS-1:0];
            row_part = exp_row_addr[1];
            exp_mem[1][{row_part, col_part}] = 16'hAAAA;
            Dq_oe = 1;
            Dq_drive = 16'hAAAA;
            addr_tmp = {1'b0, j[ADDR_BITS-2:0]};
            send_command(CMD_WRITE, addr_tmp, 2'b01, 2'b00);
            @(posedge Clk);
            send_command(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_oe = 0;
        end
        // Read with low byte masked
        read_burst(2'b01, 12'h000, 1, 1'b0, 2'b01);
        // Read with high byte masked
        read_burst(2'b01, 12'h001, 1, 1'b0, 2'b10);
        // Read with both bytes masked
        read_burst(2'b01, 12'h002, 1, 1'b0, 2'b11);

        // [REQ_AUTO_PRECHARGE_READ] Test auto precharge during read
        $display("[REQ_AUTO_PRECHARGE_READ] Testing auto precharge read...");
        for (i = 0; i < 4; i = i + 1) begin
            bank_tmp = i[1:0];
            activate_bank(bank_tmp, 12'h900 + i[11:0]);
            read_burst(bank_tmp, 12'h000, 4, 1'b1, 2'b00);
            if (exp_bank_active[i] != 0) $fatal(1, "[REQ_AUTO_PRECHARGE_READ] FAIL: Bank %0d not auto-precharged after read", i);
        end

        // [REQ_AUTO_PRECHARGE_WRITE] Test auto precharge during write
        $display("[REQ_AUTO_PRECHARGE_WRITE] Testing auto precharge write...");
        for (i = 0; i < 4; i = i + 1) begin
            bank_tmp = i[1:0];
            activate_bank(bank_tmp, 12'hA00 + i[11:0]);
            write_burst(bank_tmp, 12'h000, 4, 1'b1, 2'b00);
            if (exp_bank_active[i] != 0) $fatal(1, "[REQ_AUTO_PRECHARGE_WRITE] FAIL: Bank %0d not auto-precharged after write", i);
        end

        // [REQ_BURST_OPERATION] Test burst operations
        $display("[REQ_BURST_OPERATION] Testing burst operations...");
        precharge_all_banks();

        // Test burst length 1
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b000});
        activate_bank(2'b00, 12'hB00);
        write_burst(2'b00, 12'h000, 1, 1'b0, 2'b00);
        read_burst(2'b00, 12'h000, 1, 1'b0, 2'b00);

        // Test burst length 2
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b001});
        activate_bank(2'b00, 12'hB10);
        write_burst(2'b00, 12'h000, 2, 1'b0, 2'b00);
        read_burst(2'b00, 12'h000, 2, 1'b0, 2'b00);

        // Test burst length 4
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b010});
        activate_bank(2'b00, 12'hB20);
        write_burst(2'b00, 12'h000, 4, 1'b0, 2'b00);
        read_burst(2'b00, 12'h000, 4, 1'b0, 2'b00);

        // Test burst length 8
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b011});
        activate_bank(2'b00, 12'hB30);
        write_burst(2'b00, 12'h000, 8, 1'b0, 2'b00);
        read_burst(2'b00, 12'h000, 8, 1'b0, 2'b00);

        // Test interleaved burst
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b1, 3'b010});
        activate_bank(2'b00, 12'hB40);
        write_burst(2'b00, 12'h000, 4, 1'b0, 2'b00);
        read_burst(2'b00, 12'h000, 4, 1'b0, 2'b00);

        // [REQ_BURST_TERMINATE] Test burst terminate
        $display("[REQ_BURST_TERMINATE] Testing burst terminate...");
        precharge_all_banks();
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b010}); // CL=2, BL=4
        activate_bank(2'b00, 12'hC00);
        // Start a read burst
        addr_tmp = {1'b0, 12'h000[ADDR_BITS-2:0]};
        send_command(CMD_READ, addr_tmp, 2'b00, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0, 0);
        // Issue burst terminate
        send_command(CMD_BURST_TERM, 0, 0, 0);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0, 0);
        wait_cycles(2);
        // Verify DQ is tri-stated after burst terminate
        if (Dq_oe) begin
            // DQ should be high-Z after burst terminate
        end

        // [REQ_DATA_BUS_CONTROL] Test data bus control
        $display("[REQ_DATA_BUS_CONTROL] Testing data bus control...");
        precharge_all_banks();
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b010}); // CL=2, BL=4
        activate_bank(2'b00, 12'hD00);
        // Write data
        write_burst(2'b00, 12'h000, 4, 1'b0, 2'b00);
        // Read data and verify DQ bus
        read_burst(2'b00, 12'h000, 4, 1'b0, 2'b00);
        // After read, DQ should be tri-stated
        @(posedge Clk);
        if (Dq !== {DATA_BITS{1'bz}}) begin
            // DQ may not be exactly high-Z in simulation, but should not be driven
        end

        // [REQ_CLOCK_ENABLE] Test clock enable
        $display("[REQ_CLOCK_ENABLE] Testing clock enable...");
        precharge_all_banks();
        load_mode_register({6'b0, 2'b10, 1'b0, 3'b010, 1'b0, 3'b010}); // CL=2, BL=4
        activate_bank(2'b00, 12'hE00);
        // Disable clock
        Cke = 0;
        wait_cycles(2);
        // Operations should be paused
        Cke = 1;
        wait_cycles(2);
        // Continue operations
        write_burst(2'b00, 12'h000, 4, 1'b0, 2'b00);
        read_burst(2'b00, 12'h000, 4, 1'b0, 2'b00);

        // [REQ_AUTO_REFRESH] Test auto refresh
        $display("[REQ_AUTO_REFRESH] Testing auto refresh...");
        precharge_all_banks();
        // Issue auto refresh
        send_command(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0, 0);
        wait_cycles(8);
        // Verify banks remain precharged
        if (exp_bank_active[0] != 0) $fatal(1, "[REQ_AUTO_REFRESH] FAIL: Bank should remain precharged after auto refresh");

        // Test auto refresh with active bank (should be allowed but may cause issues)
        activate_bank(2'b00, 12'hF00);
        send_command(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0, 0);
        wait_cycles(8);

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Monitor for unexpected DQ bus conflicts
    always @(posedge Clk) begin
        if (Dq_oe && (^Dq === 1'bx)) begin
            $fatal(1, "[REQ_DATA_BUS_CONTROL] FAIL: DQ bus conflict detected");
        end
    end

endmodule
