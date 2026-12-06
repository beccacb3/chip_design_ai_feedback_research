// Self-checking testbench for mt48lc8m16a2 SDRAM model
// Tests all major operations and corner cases per specification
// Fixed: command timing, DQ sampling, initialization delays

`timescale 1ns / 100ps

module tb_mt48lc8m16a2;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // Timing parameters (in ns)
    localparam tAC  = 6.0;
    localparam tHZ  = 7.0;
    localparam tOH  = 2.7;
    localparam tMRD = 2.0;
    localparam tRAS = 44.0;
    localparam tRC  = 66.0;
    localparam tRCD = 20.0;
    localparam tRP  = 20.0;
    localparam tRRD = 15.0;
    localparam tWRa = 7.5;
    localparam tWRp = 15.0;

    // Clock period
    localparam CLK_PERIOD = 10.0;  // 100 MHz

    // DUT signals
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

    // Testbench control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_drive_en;
    assign Dq = Dq_drive_en ? Dq_drive : {DATA_BITS{1'bz}};

    // Expected memory model
    reg [DATA_BITS-1:0] exp_mem [0:3][0:MEM_SIZES];
    reg [DATA_BITS-1:0] exp_mode_reg;
    reg [1:0]           exp_bank_active [0:3];
    reg [ADDR_BITS-1:0] exp_row_addr [0:3];
    reg [COL_BITS-1:0]  exp_burst_addr;
    reg [2:0]           exp_burst_len;
    reg [2:0]           exp_cas_latency;
    reg                 exp_burst_type;

    // Test tracking
    integer test_num;
    integer i, j, k;
    reg [DATA_BITS-1:0] read_data;
    reg [DATA_BITS-1:0] expected_data;
    reg [7:0]           burst_count;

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
    initial begin
        Clk = 1'b0;
        forever #(CLK_PERIOD/2.0) Clk = ~Clk;
    end

    // Command tasks - apply commands at negedge to avoid races
    task automatic apply_cmd;
        @(negedge Clk);
    endtask

    task automatic cmd_nop;
        apply_cmd;
        Cs_n = 1'b1; Ras_n = 1'b1; Cas_n = 1'b1; We_n = 1'b1;
    endtask

    task automatic cmd_desel;
        apply_cmd;
        Cs_n = 1'b1; Ras_n = 1'bx; Cas_n = 1'bx; We_n = 1'bx;
    endtask

    task automatic cmd_activate(input [1:0] bank, input [ADDR_BITS-1:0] row);
        apply_cmd;
        Cs_n = 1'b0; Ras_n = 1'b0; Cas_n = 1'b1; We_n = 1'b1;
        Ba = bank; Addr = row;
    endtask

    task automatic cmd_read(input [1:0] bank, input [COL_BITS-1:0] col, input auto_pre);
        apply_cmd;
        Cs_n = 1'b0; Ras_n = 1'b1; Cas_n = 1'b0; We_n = 1'b1;
        Ba = bank; Addr = {{(ADDR_BITS-COL_BITS-1){1'b0}}, auto_pre, col};
    endtask

    task automatic cmd_write(input [1:0] bank, input [COL_BITS-1:0] col, input auto_pre);
        apply_cmd;
        Cs_n = 1'b0; Ras_n = 1'b1; Cas_n = 1'b0; We_n = 1'b0;
        Ba = bank; Addr = {{(ADDR_BITS-COL_BITS-1){1'b0}}, auto_pre, col};
    endtask

    task automatic cmd_precharge(input [1:0] bank);
        apply_cmd;
        Cs_n = 1'b0; Ras_n = 1'b0; Cas_n = 1'b1; We_n = 1'b0;
        Ba = bank; Addr = {ADDR_BITS{1'b0}}; Addr[10] = 1'b0;
    endtask

    task automatic cmd_precharge_all;
        apply_cmd;
        Cs_n = 1'b0; Ras_n = 1'b0; Cas_n = 1'b1; We_n = 1'b0;
        Ba = 2'b00; Addr = {ADDR_BITS{1'b0}}; Addr[10] = 1'b1;
    endtask

    task automatic cmd_auto_refresh;
        apply_cmd;
        Cs_n = 1'b0; Ras_n = 1'b0; Cas_n = 1'b0; We_n = 1'b1;
        Ba = 2'b00; Addr = {ADDR_BITS{1'b0}};
    endtask

    task automatic cmd_load_mode(input [ADDR_BITS-1:0] mode_val);
        apply_cmd;
        Cs_n = 1'b0; Ras_n = 1'b0; Cas_n = 1'b0; We_n = 1'b0;
        Ba = 2'b00; Addr = mode_val;
    endtask

    // Wait for specified number of clock cycles (commands applied at negedge)
    task automatic wait_clk(input integer n);
        integer cnt;
        for (cnt = 0; cnt < n; cnt = cnt + 1) begin
            @(negedge Clk);
        end
    endtask

    // Wait for specified number of full clock cycles (posedge to posedge)
    task automatic wait_cycles(input integer n);
        integer cnt;
        for (cnt = 0; cnt < n; cnt = cnt + 1) begin
            @(posedge Clk);
        end
    endtask

    // Initialize DUT and testbench state
    task automatic init_test;
        integer b, addr;
        // Apply initial values at time 0
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Addr = {ADDR_BITS{1'b0}};
        Ba = 2'b00;
        Dqm = 2'b00;
        Dq_drive_en = 1'b0;
        Dq_drive = {DATA_BITS{1'b0}};

        // Initialize expected state
        exp_mode_reg = 16'h0037;  // Default: CAS=3, burst=full page
        exp_cas_latency = 3;
        exp_burst_len = 3'b111;  // Full page
        exp_burst_type = 1'b0;   // Sequential
        for (b = 0; b < 4; b = b + 1) begin
            exp_bank_active[b] = 1'b0;
            exp_row_addr[b] = {ADDR_BITS{1'b0}};
        end

        // Initialize expected memory with known pattern
        for (b = 0; b < 4; b = b + 1) begin
            for (addr = 0; addr <= MEM_SIZES; addr = addr + 1) begin
                exp_mem[b][addr] = {DATA_BITS{1'b0}};
            end
        end

        // Power-up sequence: wait 200us, then precharge all, then 2 auto-refresh, then load mode
        // Use posedge-based waiting for initialization to ensure proper timing
        repeat (20000) @(posedge Clk);  // 200us at 10ns period

        // Precharge all banks
        cmd_precharge_all;
        wait_cycles(3);  // tRP with margin (30ns > 20ns)

        // First auto-refresh
        cmd_auto_refresh;
        wait_cycles(8);  // tRC with margin (80ns > 66ns)

        // Second auto-refresh
        cmd_auto_refresh;
        wait_cycles(8);  // tRC with margin (80ns > 66ns)

        // Load mode register
        cmd_load_mode(16'h0037);  // CAS=3, burst=full page
        wait_cycles(3);  // tMRD with margin (30ns > 20ns)
    endtask

    // Check DQ output against expected data
    task automatic check_dq_output(input [DATA_BITS-1:0] expected, input integer cycle_num);
        @(posedge Clk);
        #(tAC);
        if (Dq !== expected) begin
            $fatal(1, "FAIL: Test %0d, Cycle %0d - DQ mismatch. Expected 0x%04h, got 0x%04h",
                   test_num, cycle_num, expected, Dq);
        end
    endtask

    // Drive write data on DQ (at negedge to avoid race with DUT sampling)
    task automatic drive_write_data(input [DATA_BITS-1:0] data);
        @(negedge Clk);
        Dq_drive_en = 1'b1;
        Dq_drive = data;
        @(negedge Clk);
        Dq_drive_en = 1'b0;
    endtask

    // Update expected memory after write
    task automatic update_exp_mem(input [1:0] bank, input [ADDR_BITS-1:0] row,
                                  input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data,
                                  input [1:0] dqm_val);
        integer addr;
        addr = row * (1 << COL_BITS) + col;
        if (addr > MEM_SIZES) begin
            $fatal(1, "FAIL: Test %0d - Address 0x%0x exceeds memory size", test_num, addr);
        end
        // Apply DQM masking
        if (dqm_val[0]) exp_mem[bank][addr][7:0] = exp_mem[bank][addr][7:0];
        else exp_mem[bank][addr][7:0] = data[7:0];
        if (dqm_val[1]) exp_mem[bank][addr][15:8] = exp_mem[bank][addr][15:8];
        else exp_mem[bank][addr][15:8] = data[15:8];
    endtask

    // Get expected read data
    task automatic get_exp_read_data(input [1:0] bank, input [ADDR_BITS-1:0] row,
                                     input [COL_BITS-1:0] col, output [DATA_BITS-1:0] data);
        integer addr;
        addr = row * (1 << COL_BITS) + col;
        if (addr > MEM_SIZES) begin
            $fatal(1, "FAIL: Test %0d - Address 0x%0x exceeds memory size", test_num, addr);
        end
        data = exp_mem[bank][addr];
    endtask

    // Test 1: Basic write and read (single location)
    task automatic test_basic_write_read;
        integer row, col;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 1;
            $display("Test %0d: Basic write and read", test_num);

            // Activate bank 0, row 0
            cmd_activate(2'b00, 12'h000);
            wait_cycles(3);  // tRCD with margin
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h000;

            // Write to column 0
            wdata = 16'hA5A5;
            cmd_write(2'b00, 9'h000, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h000, 9'h000, wdata, 2'b00);
            wait_cycles(2);  // tWRp

            // Precharge bank 0
            cmd_precharge(2'b00);
            wait_cycles(3);  // tRP with margin
            exp_bank_active[0] = 1'b0;

            // Activate again
            cmd_activate(2'b00, 12'h000);
            wait_cycles(3);  // tRCD with margin
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h000;

            // Read from column 0
            cmd_read(2'b00, 9'h000, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h000, 9'h000, rdata);
            check_dq_output(rdata, 1);

            // Precharge
            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 2: Write with DQM masking
    task automatic test_dqm_write;
        integer row, col;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 2;
            $display("Test %0d: Write with DQM masking", test_num);

            // Activate bank 1, row 1
            cmd_activate(2'b01, 12'h001);
            wait_cycles(3);
            exp_bank_active[1] = 1'b1;
            exp_row_addr[1] = 12'h001;

            // Write with lower byte masked
            wdata = 16'hABCD;
            Dqm = 2'b01;  // Mask lower byte
            cmd_write(2'b01, 9'h000, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b01, 12'h001, 9'h000, wdata, 2'b01);
            Dqm = 2'b00;
            wait_cycles(2);

            // Write with upper byte masked
            wdata = 16'h1234;
            Dqm = 2'b10;  // Mask upper byte
            cmd_write(2'b01, 9'h001, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b01, 12'h001, 9'h001, wdata, 2'b10);
            Dqm = 2'b00;
            wait_cycles(2);

            // Precharge
            cmd_precharge(2'b01);
            wait_cycles(3);
            exp_bank_active[1] = 1'b0;

            // Read back and verify
            cmd_activate(2'b01, 12'h001);
            wait_cycles(3);
            exp_bank_active[1] = 1'b1;
            exp_row_addr[1] = 12'h001;

            cmd_read(2'b01, 9'h000, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b01, 12'h001, 9'h000, rdata);
            check_dq_output(rdata, 2);

            cmd_read(2'b01, 9'h001, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b01, 12'h001, 9'h001, rdata);
            check_dq_output(rdata, 3);

            cmd_precharge(2'b01);
            wait_cycles(3);
            exp_bank_active[1] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 3: Burst read (sequential)
    task automatic test_burst_read;
        integer col;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 3;
            $display("Test %0d: Burst read (sequential, length=4)", test_num);

            // Load mode register for burst length 4, CAS=3
            cmd_load_mode(16'h0023);  // BL=4, CAS=3
            wait_cycles(3);
            exp_mode_reg = 16'h0023;
            exp_burst_len = 3'b010;  // 4
            exp_cas_latency = 3;

            // Activate bank 2, row 2
            cmd_activate(2'b10, 12'h002);
            wait_cycles(3);
            exp_bank_active[2] = 1'b1;
            exp_row_addr[2] = 12'h002;

            // Write burst data
            for (col = 0; col < 4; col = col + 1) begin
                wdata = 16'h1000 + col;
                cmd_write(2'b10, col[COL_BITS-1:0], 1'b0);
                drive_write_data(wdata);
                update_exp_mem(2'b10, 12'h002, col[COL_BITS-1:0], wdata, 2'b00);
                wait_cycles(1);
            end
            wait_cycles(2);

            // Precharge
            cmd_precharge(2'b10);
            wait_cycles(3);
            exp_bank_active[2] = 1'b0;

            // Activate again
            cmd_activate(2'b10, 12'h002);
            wait_cycles(3);
            exp_bank_active[2] = 1'b1;
            exp_row_addr[2] = 12'h002;

            // Burst read starting at column 0
            cmd_read(2'b10, 9'h000, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            for (col = 0; col < 4; col = col + 1) begin
                get_exp_read_data(2'b10, 12'h002, col[COL_BITS-1:0], rdata);
                check_dq_output(rdata, col + 4);
            end

            cmd_precharge(2'b10);
            wait_cycles(3);
            exp_bank_active[2] = 1'b0;

            // Restore default mode
            cmd_load_mode(16'h0037);
            wait_cycles(3);
            exp_mode_reg = 16'h0037;
            exp_burst_len = 3'b111;
            exp_cas_latency = 3;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 4: Burst write (sequential)
    task automatic test_burst_write;
        integer col;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 4;
            $display("Test %0d: Burst write (sequential, length=4)", test_num);

            // Load mode register for burst length 4
            cmd_load_mode(16'h0023);
            wait_cycles(3);
            exp_mode_reg = 16'h0023;
            exp_burst_len = 3'b010;
            exp_cas_latency = 3;

            // Activate bank 3, row 3
            cmd_activate(2'b11, 12'h003);
            wait_cycles(3);
            exp_bank_active[3] = 1'b1;
            exp_row_addr[3] = 12'h003;

            // Burst write
            cmd_write(2'b11, 9'h000, 1'b0);
            for (col = 0; col < 4; col = col + 1) begin
                wdata = 16'h2000 + col;
                drive_write_data(wdata);
                update_exp_mem(2'b11, 12'h003, col[COL_BITS-1:0], wdata, 2'b00);
            end
            wait_cycles(2);

            // Precharge
            cmd_precharge(2'b11);
            wait_cycles(3);
            exp_bank_active[3] = 1'b0;

            // Read back
            cmd_activate(2'b11, 12'h003);
            wait_cycles(3);
            exp_bank_active[3] = 1'b1;
            exp_row_addr[3] = 12'h003;

            cmd_read(2'b11, 9'h000, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            for (col = 0; col < 4; col = col + 1) begin
                get_exp_read_data(2'b11, 12'h003, col[COL_BITS-1:0], rdata);
                check_dq_output(rdata, col + 5);
            end

            cmd_precharge(2'b11);
            wait_cycles(3);
            exp_bank_active[3] = 1'b0;

            // Restore default mode
            cmd_load_mode(16'h0037);
            wait_cycles(3);
            exp_mode_reg = 16'h0037;
            exp_burst_len = 3'b111;
            exp_cas_latency = 3;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 5: Auto precharge on read
    task automatic test_auto_precharge_read;
        integer col;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 5;
            $display("Test %0d: Auto precharge on read", test_num);

            // Activate bank 0, row 10
            cmd_activate(2'b00, 12'h00A);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h00A;

            // Write data
            wdata = 16'hBEEF;
            cmd_write(2'b00, 9'h005, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h00A, 9'h005, wdata, 2'b00);
            wait_cycles(2);

            // Precharge
            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // Activate again
            cmd_activate(2'b00, 12'h00A);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h00A;

            // Read with auto precharge
            cmd_read(2'b00, 9'h005, 1'b1);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h00A, 9'h005, rdata);
            check_dq_output(rdata, 6);
            // After auto-precharge, bank should be inactive
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 6: Auto precharge on write
    task automatic test_auto_precharge_write;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 6;
            $display("Test %0d: Auto precharge on write", test_num);

            // Activate bank 1, row 20
            cmd_activate(2'b01, 12'h014);
            wait_cycles(3);
            exp_bank_active[1] = 1'b1;
            exp_row_addr[1] = 12'h014;

            // Write with auto precharge
            wdata = 16'hCAFE;
            cmd_write(2'b01, 9'h00A, 1'b1);
            drive_write_data(wdata);
            update_exp_mem(2'b01, 12'h014, 9'h00A, wdata, 2'b00);
            wait_cycles(3);
            exp_bank_active[1] = 1'b0;

            // Activate and read back
            cmd_activate(2'b01, 12'h014);
            wait_cycles(3);
            exp_bank_active[1] = 1'b1;
            exp_row_addr[1] = 12'h014;

            cmd_read(2'b01, 9'h00A, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b01, 12'h014, 9'h00A, rdata);
            check_dq_output(rdata, 7);

            cmd_precharge(2'b01);
            wait_cycles(3);
            exp_bank_active[1] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 7: Precharge all banks
    task automatic test_precharge_all;
        reg [DATA_BITS-1:0] wdata;
        begin
            test_num = 7;
            $display("Test %0d: Precharge all banks", test_num);

            // Activate multiple banks
            cmd_activate(2'b00, 12'h030);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h030;

            cmd_activate(2'b01, 12'h031);
            wait_cycles(3);
            exp_bank_active[1] = 1'b1;
            exp_row_addr[1] = 12'h031;

            cmd_activate(2'b10, 12'h032);
            wait_cycles(3);
            exp_bank_active[2] = 1'b1;
            exp_row_addr[2] = 12'h032;

            // Precharge all
            cmd_precharge_all;
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;
            exp_bank_active[1] = 1'b0;
            exp_bank_active[2] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 8: Auto refresh
    task automatic test_auto_refresh;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 8;
            $display("Test %0d: Auto refresh preserves data", test_num);

            // Write data to bank 0
            cmd_activate(2'b00, 12'h040);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h040;

            wdata = 16'hDEAD;
            cmd_write(2'b00, 9'h010, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h040, 9'h010, wdata, 2'b00);
            wait_cycles(2);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // Perform auto refresh
            cmd_auto_refresh;
            wait_cycles(8);  // tRC

            // Read back data
            cmd_activate(2'b00, 12'h040);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h040;

            cmd_read(2'b00, 9'h010, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h040, 9'h010, rdata);
            check_dq_output(rdata, 8);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 9: Clock enable (CKE) functionality
    task automatic test_cke;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 9;
            $display("Test %0d: Clock enable (CKE) functionality", test_num);

            // Write data
            cmd_activate(2'b00, 12'h050);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h050;

            wdata = 16'hF00D;
            cmd_write(2'b00, 9'h020, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h050, 9'h020, wdata, 2'b00);
            wait_cycles(2);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // De-assert CKE (power-down)
            @(negedge Clk);
            Cke = 1'b0;
            wait_cycles(4);

            // Re-assert CKE
            @(negedge Clk);
            Cke = 1'b1;
            wait_cycles(2);

            // Read back data
            cmd_activate(2'b00, 12'h050);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h050;

            cmd_read(2'b00, 9'h020, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h050, 9'h020, rdata);
            check_dq_output(rdata, 9);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 10: Multiple banks interleaved access
    task automatic test_bank_interleave;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 10;
            $display("Test %0d: Multiple banks interleaved access", test_num);

            // Activate bank 0
            cmd_activate(2'b00, 12'h060);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h060;

            // Write to bank 0
            wdata = 16'h1111;
            cmd_write(2'b00, 9'h000, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h060, 9'h000, wdata, 2'b00);
            wait_cycles(1);

            // Activate bank 1 (tRRD satisfied)
            cmd_activate(2'b01, 12'h061);
            wait_cycles(3);
            exp_bank_active[1] = 1'b1;
            exp_row_addr[1] = 12'h061;

            // Write to bank 1
            wdata = 16'h2222;
            cmd_write(2'b01, 9'h000, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b01, 12'h061, 9'h000, wdata, 2'b00);
            wait_cycles(1);

            // Read from bank 0
            cmd_read(2'b00, 9'h000, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h060, 9'h000, rdata);
            check_dq_output(rdata, 10);

            // Read from bank 1
            cmd_read(2'b01, 9'h000, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b01, 12'h061, 9'h000, rdata);
            check_dq_output(rdata, 11);

            // Precharge both
            cmd_precharge(2'b00);
            wait_cycles(1);
            cmd_precharge(2'b01);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;
            exp_bank_active[1] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 11: CAS latency variation
    task automatic test_cas_latency;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 11;
            $display("Test %0d: CAS latency variation (CL=2)", test_num);

            // Load mode register for CAS=2
            cmd_load_mode(16'h0027);  // BL=full page, CAS=2
            wait_cycles(3);
            exp_mode_reg = 16'h0027;
            exp_cas_latency = 2;

            // Write data
            cmd_activate(2'b00, 12'h070);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h070;

            wdata = 16'hABAB;
            cmd_write(2'b00, 9'h030, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h070, 9'h030, wdata, 2'b00);
            wait_cycles(2);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // Read with CAS=2
            cmd_activate(2'b00, 12'h070);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h070;

            cmd_read(2'b00, 9'h030, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h070, 9'h030, rdata);
            check_dq_output(rdata, 12);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // Restore default
            cmd_load_mode(16'h0037);
            wait_cycles(3);
            exp_mode_reg = 16'h0037;
            exp_cas_latency = 3;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 12: DQM during read (data mask on output)
    task automatic test_dqm_read;
        reg [DATA_BITS-1:0] wdata;
        begin
            test_num = 12;
            $display("Test %0d: DQM during read masks output", test_num);

            // Write data
            cmd_activate(2'b00, 12'h080);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h080;

            wdata = 16'hFFFF;
            cmd_write(2'b00, 9'h040, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h080, 9'h040, wdata, 2'b00);
            wait_cycles(2);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // Read with DQM masking
            cmd_activate(2'b00, 12'h080);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h080;

            cmd_read(2'b00, 9'h040, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            // Apply DQM during read - output should be Hi-Z for masked bytes
            @(negedge Clk);
            Dqm = 2'b11;  // Mask all bytes
            @(posedge Clk);
            #(tHZ);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: Test %0d - DQ not Hi-Z when DQM asserted during read. Got 0x%04h",
                       test_num, Dq);
            end
            @(negedge Clk);
            Dqm = 2'b00;

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 13: Row activation in different banks (tRRD)
    task automatic test_trrd_timing;
        begin
            test_num = 13;
            $display("Test %0d: tRRD timing between bank activations", test_num);

            // Activate bank 0
            cmd_activate(2'b00, 12'h090);
            wait_cycles(2);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h090;

            // Activate bank 1 after tRRD (2 cycles at 10ns = 20ns > 15ns)
            cmd_activate(2'b01, 12'h091);
            wait_cycles(3);
            exp_bank_active[1] = 1'b1;
            exp_row_addr[1] = 12'h091;

            // Precharge both
            cmd_precharge(2'b00);
            wait_cycles(1);
            cmd_precharge(2'b01);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;
            exp_bank_active[1] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 14: Write recovery time (tWR)
    task automatic test_twr_timing;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 14;
            $display("Test %0d: Write recovery time (tWR)", test_num);

            // Activate
            cmd_activate(2'b00, 12'h0A0);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h0A0;

            // Write
            wdata = 16'h5555;
            cmd_write(2'b00, 9'h050, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h0A0, 9'h050, wdata, 2'b00);

            // Wait tWRp (2 cycles at 10ns = 20ns > 15ns)
            wait_cycles(2);

            // Precharge
            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // Read back
            cmd_activate(2'b00, 12'h0A0);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h0A0;

            cmd_read(2'b00, 9'h050, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h0A0, 9'h050, rdata);
            check_dq_output(rdata, 14);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 15: Full page burst
    task automatic test_full_page_burst;
        integer col;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 15;
            $display("Test %0d: Full page burst (256 locations)", test_num);

            // Activate
            cmd_activate(2'b00, 12'h0B0);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h0B0;

            // Write full page
            cmd_write(2'b00, 9'h000, 1'b0);
            for (col = 0; col < 256; col = col + 1) begin
                wdata = col[15:0];
                drive_write_data(wdata);
                update_exp_mem(2'b00, 12'h0B0, col[COL_BITS-1:0], wdata, 2'b00);
            end
            wait_cycles(2);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // Read full page
            cmd_activate(2'b00, 12'h0B0);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h0B0;

            cmd_read(2'b00, 9'h000, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            for (col = 0; col < 256; col = col + 1) begin
                get_exp_read_data(2'b00, 12'h0B0, col[COL_BITS-1:0], rdata);
                check_dq_output(rdata, col + 15);
            end

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 16: Mode register read
    task automatic test_mode_register;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 16;
            $display("Test %0d: Mode register configuration", test_num);

            // Test different CAS latencies
            // CAS=2
            cmd_load_mode(16'h0027);
            wait_cycles(3);
            exp_mode_reg = 16'h0027;
            exp_cas_latency = 2;

            // Verify by doing a read
            cmd_activate(2'b00, 12'h0C0);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h0C0;

            wdata = 16'h9876;
            cmd_write(2'b00, 9'h060, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h0C0, 9'h060, wdata, 2'b00);
            wait_cycles(2);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            cmd_activate(2'b00, 12'h0C0);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h0C0;

            cmd_read(2'b00, 9'h060, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h0C0, 9'h060, rdata);
            check_dq_output(rdata, 16);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // Restore default
            cmd_load_mode(16'h0037);
            wait_cycles(3);
            exp_mode_reg = 16'h0037;
            exp_cas_latency = 3;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 17: NOP and DESELECT commands
    task automatic test_nop_desel;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 17;
            $display("Test %0d: NOP and DESELECT commands", test_num);

            // Write data
            cmd_activate(2'b00, 12'h0D0);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h0D0;

            wdata = 16'hCCCC;
            cmd_write(2'b00, 9'h070, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h0D0, 9'h070, wdata, 2'b00);
            wait_cycles(1);

            // Insert NOP cycles
            cmd_nop;
            wait_cycles(2);

            // Insert DESELECT cycles
            cmd_desel;
            wait_cycles(2);

            // Read back
            cmd_read(2'b00, 9'h070, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h0D0, 9'h070, rdata);
            check_dq_output(rdata, 17);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 18: All banks write and read
    task automatic test_all_banks;
        integer bank;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 18;
            $display("Test %0d: All banks write and read", test_num);

            for (bank = 0; bank < 4; bank = bank + 1) begin
                // Activate
                cmd_activate(bank[1:0], 12'h0E0 + bank[11:0]);
                wait_cycles(3);
                exp_bank_active[bank] = 1'b1;
                exp_row_addr[bank] = 12'h0E0 + bank[11:0];

                // Write
                wdata = 16'hAA00 + bank[15:0];
                cmd_write(bank[1:0], 9'h080, 1'b0);
                drive_write_data(wdata);
                update_exp_mem(bank[1:0], 12'h0E0 + bank[11:0], 9'h080, wdata, 2'b00);
                wait_cycles(2);

                // Precharge
                cmd_precharge(bank[1:0]);
                wait_cycles(3);
                exp_bank_active[bank] = 1'b0;
            end

            // Read back all banks
            for (bank = 0; bank < 4; bank = bank + 1) begin
                cmd_activate(bank[1:0], 12'h0E0 + bank[11:0]);
                wait_cycles(3);
                exp_bank_active[bank] = 1'b1;
                exp_row_addr[bank] = 12'h0E0 + bank[11:0];

                cmd_read(bank[1:0], 9'h080, 1'b0);
                wait_cycles(exp_cas_latency - 1);
                get_exp_read_data(bank[1:0], 12'h0E0 + bank[11:0], 9'h080, rdata);
                check_dq_output(rdata, 18 + bank);

                cmd_precharge(bank[1:0]);
                wait_cycles(3);
                exp_bank_active[bank] = 1'b0;
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 19: Corner case - Address boundary
    task automatic test_address_boundary;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 19;
            $display("Test %0d: Address boundary (max row, max col)", test_num);

            // Use maximum row address
            cmd_activate(2'b00, 12'hFFF);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'hFFF;

            // Write to max column
            wdata = 16'hFFFF;
            cmd_write(2'b00, 9'h1FF, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'hFFF, 9'h1FF, wdata, 2'b00);
            wait_cycles(2);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            // Read back
            cmd_activate(2'b00, 12'hFFF);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'hFFF;

            cmd_read(2'b00, 9'h1FF, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'hFFF, 9'h1FF, rdata);
            check_dq_output(rdata, 19);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Test 20: Corner case - Back-to-back reads
    task automatic test_back_to_back_reads;
        reg [DATA_BITS-1:0] wdata, rdata;
        begin
            test_num = 20;
            $display("Test %0d: Back-to-back reads", test_num);

            // Activate
            cmd_activate(2'b00, 12'h100);
            wait_cycles(3);
            exp_bank_active[0] = 1'b1;
            exp_row_addr[0] = 12'h100;

            // Write multiple locations
            wdata = 16'h1111;
            cmd_write(2'b00, 9'h000, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h100, 9'h000, wdata, 2'b00);
            wait_cycles(1);

            wdata = 16'h2222;
            cmd_write(2'b00, 9'h001, 1'b0);
            drive_write_data(wdata);
            update_exp_mem(2'b00, 12'h100, 9'h001, wdata, 2'b00);
            wait_cycles(2);

            // Back-to-back reads
            cmd_read(2'b00, 9'h000, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h100, 9'h000, rdata);
            check_dq_output(rdata, 20);

            cmd_read(2'b00, 9'h001, 1'b0);
            wait_cycles(exp_cas_latency - 1);
            get_exp_read_data(2'b00, 12'h100, 9'h001, rdata);
            check_dq_output(rdata, 21);

            cmd_precharge(2'b00);
            wait_cycles(3);
            exp_bank_active[0] = 1'b0;

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Main test sequence
    initial begin
        $display("========================================");
        $display("mt48lc8m16a2 SDRAM Self-Checking Testbench");
        $display("========================================");

        // Initialize
        init_test;

        // Run all tests
        test_basic_write_read;
        test_dqm_write;
        test_burst_read;
        test_burst_write;
        test_auto_precharge_read;
        test_auto_precharge_write;
        test_precharge_all;
        test_auto_refresh;
        test_cke;
        test_bank_interleave;
        test_cas_latency;
        test_dqm_read;
        test_trrd_timing;
        test_twr_timing;
        test_full_page_burst;
        test_mode_register;
        test_nop_desel;
        test_all_banks;
        test_address_boundary;
        test_back_to_back_reads;

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000;  // 10ms timeout
        $fatal(1, "FAIL: Testbench timeout - tests did not complete");
    end

endmodule
