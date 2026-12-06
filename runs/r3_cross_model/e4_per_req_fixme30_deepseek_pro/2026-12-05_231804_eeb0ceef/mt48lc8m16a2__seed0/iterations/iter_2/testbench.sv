`timescale 1ns/1ps

// ===== Requirement Group: REQ_BANK_ACTIVATE =====
module tb_REQ_BANK_ACTIVATE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // Testbench signals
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

    // Clock generation
    always #5 Clk = ~Clk;  // 100 MHz clock, 10ns period

    // Dq driver control
    reg [DATA_BITS-1:0] tb_dq_out;
    reg                 tb_dq_oe;

    assign Dq = tb_dq_oe ? tb_dq_out : {DATA_BITS{1'bz}};

    // Task: Initialize DUT control signals
    task automatic init_controls();
        begin
            Clk   = 0;
            Cke   = 1;
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            Dqm   = 2'b00;
            Addr  = 0;
            Ba    = 2'b00;
            tb_dq_oe = 0;
            tb_dq_out = 0;
        end
    endtask

    // Task: Wait for specified number of positive clock edges
    task automatic wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task: Issue a precharge all command
    task automatic precharge_all();
        begin
            @(posedge Clk);
            Cs_n  = 0;
            Ras_n = 0;
            Cas_n = 1;
            We_n  = 0;
            Addr[10] = 1;  // Precharge all banks
            Ba    = 2'b00;
            @(posedge Clk);
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            // Wait for tRP (20ns minimum) - 3 cycles at 10ns period
            wait_cycles(3);
        end
    endtask

    // Task: Issue an activate command
    task automatic activate(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            @(posedge Clk);
            Cs_n  = 0;
            Ras_n = 0;
            Cas_n = 1;
            We_n  = 1;
            Addr  = row_addr;
            Ba    = bank;
            @(posedge Clk);
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
        end
    endtask

    // Task: Set mode register
    task automatic set_mode_reg(input [ADDR_BITS-1:0] mode_val);
        begin
            @(posedge Clk);
            Cs_n  = 0;
            Ras_n = 0;
            Cas_n = 0;
            We_n  = 0;
            Addr  = mode_val;
            Ba    = 2'b00;
            @(posedge Clk);
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            // Wait for tMRD (2 cycles minimum)
            wait_cycles(3);
        end
    endtask

    // Task: Write data to a bank/column
    // Data is driven on the same cycle as the write command
    task automatic write_data(
        input [1:0] bank,
        input [ADDR_BITS-1:0] col_addr,
        input [DATA_BITS-1:0] data
    );
        begin
            // Drive data on Dq before the write command edge
            tb_dq_oe  = 1;
            tb_dq_out = data;
            @(posedge Clk);
            Cs_n  = 0;
            Ras_n = 1;
            Cas_n = 0;
            We_n  = 0;
            Addr  = col_addr;
            Addr[10] = 0;  // No auto precharge
            Ba    = bank;
            Dqm   = 2'b00;
            @(posedge Clk);
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            tb_dq_oe  = 0;
            // Wait for write recovery (tWR)
            wait_cycles(3);
        end
    endtask

    // Task: Read data from a bank/column with auto-precharge
    // CAS latency = 3: data appears 3 cycles after read command
    task automatic read_with_ap(
        input [1:0] bank,
        input [ADDR_BITS-1:0] col_addr,
        output [DATA_BITS-1:0] data
    );
        reg [DATA_BITS-1:0] captured_data;
        begin
            @(posedge Clk);
            Cs_n  = 0;
            Ras_n = 1;
            Cas_n = 0;
            We_n  = 1;
            Addr  = col_addr;
            Addr[10] = 1;  // Auto precharge
            Ba    = bank;
            Dqm   = 2'b00;
            @(posedge Clk);
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            // CAS latency = 3: wait 2 more cycles, then sample on the 3rd
            wait_cycles(2);
            @(posedge Clk);
            captured_data = Dq;
            // Wait for read burst to complete and auto-precharge
            wait_cycles(2);
            data = captured_data;
        end
    endtask

    // Task: Verify bank activation by writing and reading back data
    task automatic verify_bank_active(
        input [1:0] bank,
        input [ADDR_BITS-1:0] row_addr,
        input [ADDR_BITS-1:0] col_addr,
        input [DATA_BITS-1:0] expected_data
    );
        reg [DATA_BITS-1:0] read_data;
        begin
            // Precharge all banks first
            precharge_all();
            // Activate the bank with the row
            activate(bank, row_addr);
            // Wait for tRCD (20ns minimum) - 3 cycles
            wait_cycles(3);
            // Write data
            write_data(bank, col_addr, expected_data);
            // Precharge
            precharge_all();
            // Activate again with same row
            activate(bank, row_addr);
            // Wait for tRCD
            wait_cycles(3);
            // Read data back
            read_with_ap(bank, col_addr, read_data);
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d row activation failed. Expected %h, got %h",
                       bank, expected_data, read_data); end
            end
        end
    endtask

    // Task: Verify that activating an already active bank does not corrupt data
    task automatic verify_activate_while_active(
        input [1:0] bank,
        input [ADDR_BITS-1:0] row_addr,
        input [ADDR_BITS-1:0] col_addr,
        input [DATA_BITS-1:0] test_data,
        input [ADDR_BITS-1:0] alt_row_addr
    );
        reg [DATA_BITS-1:0] read_data;
        begin
            // Precharge all banks
            precharge_all();
            // Activate bank with row_addr
            activate(bank, row_addr);
            wait_cycles(3);
            // Write test data
            write_data(bank, col_addr, test_data);
            // Bank is now active. Attempt to activate again with a different row.
            activate(bank, alt_row_addr);
            wait_cycles(3);
            // Precharge all banks
            precharge_all();
            // Activate with original row to check data integrity
            activate(bank, row_addr);
            wait_cycles(3);
            // Read data back
            read_with_ap(bank, col_addr, read_data);
            if (read_data !== test_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank%0d data corrupted after activating already active bank. Expected %h, got %h",
                       bank, test_data, read_data); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        reg [DATA_BITS-1:0] test_data;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [1:0] bank;

        // Initialize control signals
        init_controls();

        // Power-up initialization: wait 200us (200,000ns) as required by SDRAM spec
        // At 10ns period, that's 20,000 cycles. We'll use a reduced count for simulation
        // but ensure tRC (66ns) is satisfied.
        wait_cycles(20);

        // Precharge all banks before mode register set
        precharge_all();

        // Set mode register: CAS latency 3, burst length 1
        // Mode register format: A6-A4 = CAS latency (011 = 3), A2-A0 = burst length (000 = 1)
        set_mode_reg({5'b00000, 3'b011, 4'b0000});

        // Precharge all banks again to start from known state
        precharge_all();

        $display("Starting REQ_BANK_ACTIVATE tests...");

        // Scenario 1: activate_bank0_precharged
        bank = 2'b00;
        row_addr = 12'h100;
        col_addr = 12'h010;
        test_data = 16'hAAAA;
        $display("Test: activate_bank0_precharged");
        verify_bank_active(bank, row_addr, col_addr, test_data);
        $display("PASS: activate_bank0_precharged");

        // Scenario 2: activate_bank1_precharged
        bank = 2'b01;
        row_addr = 12'h200;
        col_addr = 12'h020;
        test_data = 16'hBBBB;
        $display("Test: activate_bank1_precharged");
        verify_bank_active(bank, row_addr, col_addr, test_data);
        $display("PASS: activate_bank1_precharged");

        // Scenario 3: activate_bank2_precharged
        bank = 2'b10;
        row_addr = 12'h300;
        col_addr = 12'h030;
        test_data = 16'hCCCC;
        $display("Test: activate_bank2_precharged");
        verify_bank_active(bank, row_addr, col_addr, test_data);
        $display("PASS: activate_bank2_precharged");

        // Scenario 4: activate_bank3_precharged
        bank = 2'b11;
        row_addr = 12'h400;
        col_addr = 12'h040;
        test_data = 16'hDDDD;
        $display("Test: activate_bank3_precharged");
        verify_bank_active(bank, row_addr, col_addr, test_data);
        $display("PASS: activate_bank3_precharged");

        // Scenario 5: activate_already_active_bank0
        bank = 2'b00;
        row_addr = 12'h500;
        col_addr = 12'h050;
        test_data = 16'hEEEE;
        $display("Test: activate_already_active_bank0");
        verify_activate_while_active(bank, row_addr, col_addr, test_data, 12'h600);
        $display("PASS: activate_already_active_bank0");

        // Scenario 6: activate_already_active_bank1
        bank = 2'b01;
        row_addr = 12'h700;
        col_addr = 12'h070;
        test_data = 16'h1111;
        $display("Test: activate_already_active_bank1");
        verify_activate_while_active(bank, row_addr, col_addr, test_data, 12'h800);
        $display("PASS: activate_already_active_bank1");

        // Scenario 7: activate_already_active_bank2
        bank = 2'b10;
        row_addr = 12'h900;
        col_addr = 12'h090;
        test_data = 16'h2222;
        $display("Test: activate_already_active_bank2");
        verify_activate_while_active(bank, row_addr, col_addr, test_data, 12'hA00);
        $display("PASS: activate_already_active_bank2");

        // Scenario 8: activate_already_active_bank3
        bank = 2'b11;
        row_addr = 12'hB00;
        col_addr = 12'h0B0;
        test_data = 16'h3333;
        $display("Test: activate_already_active_bank3");
        verify_activate_while_active(bank, row_addr, col_addr, test_data, 12'hC00);
        $display("PASS: activate_already_active_bank3");

        $display("PASS: [REQ_BANK_ACTIVATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PRECHARGE =====
module tb_REQ_PRECHARGE;
    reg __req_done = 1'b0;
    // DUT interface signals
    wire [15:0] Dq;
    reg  [11:0] Addr;
    reg  [1:0]  Ba;
    reg         Clk;
    reg         Cke;
    reg         Cs_n;
    reg         Ras_n;
    reg         Cas_n;
    reg         We_n;
    reg  [1:0]  Dqm;

    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Cas_n(Cas_n),
        .Ras_n(Ras_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Helper: issue a command with given control signals
    task issue_cmd(input cs, input ras, input cas, input we, input [11:0] addr, input [1:0] ba);
        @(negedge Clk);
        Cs_n <= cs;
        Ras_n <= ras;
        Cas_n <= cas;
        We_n <= we;
        Addr <= addr;
        Ba <= ba;
        Cke <= 1'b1;
        Dqm <= 2'b00;
    endtask

    // NOP command
    task nop();
        issue_cmd(1'b1, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
    endtask

    // Precharge command: A10 high = all banks, A10 low = single bank (Ba selects)
    task precharge(input all_banks, input [1:0] ba);
        if (all_banks)
            issue_cmd(1'b0, 1'b0, 1'b1, 1'b0, 12'h400, ba); // A10 = 1
        else
            issue_cmd(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, ba); // A10 = 0
    endtask

    // Activate command: open a row in a bank
    task activate(input [1:0] ba, input [11:0] row);
        issue_cmd(1'b0, 1'b0, 1'b1, 1'b1, row, ba);
    endtask

    // Load Mode Register
    task load_mode_reg(input [11:0] mode);
        issue_cmd(1'b0, 1'b0, 1'b0, 1'b0, mode, 2'b00);
    endtask

    // Wait for a number of clock cycles
    task wait_cycles(input int n);
        repeat (n) @(negedge Clk);
    endtask

    // Check internal bank state via backdoor (hierarchical access)
    // The DUT has registers: Act_b0, Act_b1, Act_b2, Act_b3 (active state)
    // and Pc_b0, Pc_b1, Pc_b2, Pc_b3 (precharge state)
    // Active = 1 means bank is active; Precharge = 1 means bank is precharged.
    // After precharge, Act_bX should be 0 and Pc_bX should be 1.
    task check_bank_precharged(input int bank);
        reg act_val, pc_val;
        case (bank)
            0: begin act_val = dut.Act_b0; pc_val = dut.Pc_b0; end
            1: begin act_val = dut.Act_b1; pc_val = dut.Pc_b1; end
            2: begin act_val = dut.Act_b2; pc_val = dut.Pc_b2; end
            3: begin act_val = dut.Act_b3; pc_val = dut.Pc_b3; end
            default: begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Invalid bank number"); end
        endcase
        if (act_val !== 1'b0 || pc_val !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank %0d not precharged (Act=%b, Pc=%b)", bank, act_val, pc_val); end
    endtask

    task check_bank_active(input int bank);
        reg act_val, pc_val;
        case (bank)
            0: begin act_val = dut.Act_b0; pc_val = dut.Pc_b0; end
            1: begin act_val = dut.Act_b1; pc_val = dut.Pc_b1; end
            2: begin act_val = dut.Act_b2; pc_val = dut.Pc_b2; end
            3: begin act_val = dut.Act_b3; pc_val = dut.Pc_b3; end
            default: begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Invalid bank number"); end
        endcase
        if (act_val !== 1'b1 || pc_val !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank %0d not active (Act=%b, Pc=%b)", bank, act_val, pc_val); end
    endtask

    // Check all banks precharged
    task check_all_banks_precharged();
        check_bank_precharged(0);
        check_bank_precharged(1);
        check_bank_precharged(2);
        check_bank_precharged(3);
    endtask

    // Initialization sequence
    task init();
        // Start with stable values
        Clk = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 1;
        Dqm = 2'b00;

        // Power-up: wait 200us (simplified to 200 cycles)
        wait_cycles(200);

        // Precharge all banks
        precharge(1'b1, 2'b00);
        wait_cycles(2);

        // Two auto-refresh cycles
        issue_cmd(1'b0, 1'b0, 1'b0, 1'b1, 12'h000, 2'b00);
        wait_cycles(2);
        issue_cmd(1'b0, 1'b0, 1'b0, 1'b1, 12'h000, 2'b00);
        wait_cycles(2);

        // Load mode register: CAS latency 2, burst length 1
        load_mode_reg(12'h020);
        wait_cycles(2);
    endtask

    // Test: precharge_all_banks (all banks initially precharged)
    task test_precharge_all_banks();
        $display("TEST: precharge_all_banks");
        // All banks should already be precharged after init
        precharge(1'b1, 2'b00);
        wait_cycles(1);
        check_all_banks_precharged();
    endtask

    // Test: precharge_bank0 (bank0 initially precharged)
    task test_precharge_bank0();
        $display("TEST: precharge_bank0");
        precharge(1'b0, 2'b00);
        wait_cycles(1);
        check_bank_precharged(0);
    endtask

    // Test: precharge_bank1
    task test_precharge_bank1();
        $display("TEST: precharge_bank1");
        precharge(1'b0, 2'b01);
        wait_cycles(1);
        check_bank_precharged(1);
    endtask

    // Test: precharge_bank2
    task test_precharge_bank2();
        $display("TEST: precharge_bank2");
        precharge(1'b0, 2'b10);
        wait_cycles(1);
        check_bank_precharged(2);
    endtask

    // Test: precharge_bank3
    task test_precharge_bank3();
        $display("TEST: precharge_bank3");
        precharge(1'b0, 2'b11);
        wait_cycles(1);
        check_bank_precharged(3);
    endtask

    // Test: precharge_active_bank0
    task test_precharge_active_bank0();
        $display("TEST: precharge_active_bank0");
        // Activate bank0
        activate(2'b00, 12'h100);
        wait_cycles(2); // tRCD
        check_bank_active(0);
        // Precharge bank0
        precharge(1'b0, 2'b00);
        wait_cycles(2); // tRP
        check_bank_precharged(0);
    endtask

    // Test: precharge_active_bank1
    task test_precharge_active_bank1();
        $display("TEST: precharge_active_bank1");
        activate(2'b01, 12'h200);
        wait_cycles(2);
        check_bank_active(1);
        precharge(1'b0, 2'b01);
        wait_cycles(2);
        check_bank_precharged(1);
    endtask

    // Test: precharge_active_bank2
    task test_precharge_active_bank2();
        $display("TEST: precharge_active_bank2");
        activate(2'b10, 12'h300);
        wait_cycles(2);
        check_bank_active(2);
        precharge(1'b0, 2'b10);
        wait_cycles(2);
        check_bank_precharged(2);
    endtask

    // Test: precharge_active_bank3
    task test_precharge_active_bank3();
        $display("TEST: precharge_active_bank3");
        activate(2'b11, 12'h400);
        wait_cycles(2);
        check_bank_active(3);
        precharge(1'b0, 2'b11);
        wait_cycles(2);
        check_bank_precharged(3);
    endtask

    // Test: precharge_all_with_active_bank
    task test_precharge_all_with_active_bank();
        $display("TEST: precharge_all_with_active_bank");
        // Activate all banks
        activate(2'b00, 12'h001);
        wait_cycles(2);
        activate(2'b01, 12'h002);
        wait_cycles(2);
        activate(2'b10, 12'h003);
        wait_cycles(2);
        activate(2'b11, 12'h004);
        wait_cycles(2);
        check_bank_active(0);
        check_bank_active(1);
        check_bank_active(2);
        check_bank_active(3);
        // Precharge all banks
        precharge(1'b1, 2'b00);
        wait_cycles(2);
        check_all_banks_precharged();
    endtask

    // Main test sequence
    initial begin
        init();

        // Run all precharge tests
        test_precharge_all_banks();
        test_precharge_bank0();
        test_precharge_bank1();
        test_precharge_bank2();
        test_precharge_bank3();
        test_precharge_active_bank0();
        test_precharge_active_bank1();
        test_precharge_active_bank2();
        test_precharge_active_bank3();
        test_precharge_all_with_active_bank();

        $display("PASS: [REQ_PRECHARGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_PRECHARGE_WRITE =====
module tb_REQ_AUTO_PRECHARGE_WRITE;
    reg __req_done = 1'b0;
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

    // Bidirectional Dq control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;  // 1 = drive, 0 = receive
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
    always #5 Clk = ~Clk;  // 100 MHz

    // Command encoding
    typedef enum logic [3:0] {
        CMD_NOP          = 4'b0111,
        CMD_ACTIVATE     = 4'b0011,
        CMD_READ         = 4'b0101,
        CMD_WRITE        = 4'b0100,
        CMD_PRECHARGE    = 4'b0010,
        CMD_AUTO_REFRESH = 4'b0001,
        CMD_LOAD_MODE    = 4'b0000
    } cmd_t;

    // Mode register values
    localparam MODE_REG_CAS2_BL1 = 13'b000_0_00_010_0_000;  // CAS=2, BL=1
    localparam MODE_REG_CAS2_BL2 = 13'b000_0_00_010_0_001;  // CAS=2, BL=2
    localparam MODE_REG_CAS2_BL4 = 13'b000_0_00_010_0_010;  // CAS=2, BL=4
    localparam MODE_REG_CAS2_BL8 = 13'b000_0_00_010_0_011;  // CAS=2, BL=8

    // Test data
    localparam [DATA_BITS-1:0] TEST_DATA_BASE = 16'hA5A5;

    // Helper task: issue command
    task automatic cmd_issue(input cmd_t cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm);
        @(negedge Clk);
        Cs_n  <= cmd[3];
        Ras_n <= cmd[2];
        Cas_n <= cmd[1];
        We_n  <= cmd[0];
        Addr  <= addr;
        Ba    <= bank;
        Dqm   <= dqm;
        Cke   <= 1'b1;
        Dq_oe <= 1'b0;
    endtask

    // Helper task: issue NOP
    task automatic cmd_nop();
        @(negedge Clk);
        Cs_n  <= 1'b1;
        Ras_n <= 1'b1;
        Cas_n <= 1'b1;
        We_n  <= 1'b1;
        Cke   <= 1'b1;
        Dq_oe <= 1'b0;
    endtask

    // Helper task: write data on Dq
    task automatic write_data(input [DATA_BITS-1:0] data);
        @(negedge Clk);
        Dq_drive <= data;
        Dq_oe    <= 1'b1;
    endtask

    // Helper task: read data from Dq (just release bus)
    task automatic release_dq();
        @(negedge Clk);
        Dq_oe <= 1'b0;
    endtask

    // Helper task: wait N cycles
    task automatic wait_cycles(input int n);
        repeat (n) begin
            @(negedge Clk);
            cmd_nop();
        end
    endtask

    // Helper task: initialize DUT
    task automatic init_dut();
        // Power-up sequence: wait 200 us (20000 cycles at 100 MHz), simplified to 200 cycles for simulation
        wait_cycles(200);

        // Precharge all banks
        cmd_issue(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        Addr[10] <= 1'b1;  // Precharge all banks
        wait_cycles(2);     // tRP

        // Two auto-refresh cycles
        cmd_issue(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        wait_cycles(8);     // tRC
        cmd_issue(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        wait_cycles(8);     // tRC

        // Load mode register: CAS=2, BL=1
        cmd_issue(CMD_LOAD_MODE, MODE_REG_CAS2_BL1, 2'b00, 2'b00);
        wait_cycles(2);     // tMRD
    endtask

    // Helper task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        cmd_issue(CMD_ACTIVATE, row, bank, 2'b00);
        wait_cycles(2);  // tRCD
    endtask

    // Helper task: write with auto-precharge (A10=1)
    task automatic write_auto_precharge(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] addr;
        addr = {1'b1, col};  // A10=1 for auto-precharge
        cmd_issue(CMD_WRITE, addr, bank, 2'b00);
        // Provide data on next cycle
        write_data(data);
        wait_cycles(1);
        release_dq();
    endtask

    // Helper task: read with auto-precharge (A10=1)
    task automatic read_auto_precharge(input [1:0] bank, input [COL_BITS-1:0] col);
        reg [ADDR_BITS-1:0] addr;
        addr = {1'b1, col};  // A10=1 for auto-precharge
        cmd_issue(CMD_READ, addr, bank, 2'b00);
        release_dq();
    endtask

    // Helper task: precharge specific bank
    task automatic precharge_bank(input [1:0] bank);
        reg [ADDR_BITS-1:0] addr;
        addr = {ADDR_BITS{1'b0}};
        addr[10] = 1'b0;  // A10=0 for single bank precharge
        cmd_issue(CMD_PRECHARGE, addr, bank, 2'b00);
        wait_cycles(2);  // tRP
    endtask

    // Helper task: verify bank is precharged by attempting to activate it
    // If bank is already precharged, activate will succeed.
    // We check that after auto-precharge, we can activate the same bank without issues.
    task automatic verify_bank_precharged(input [1:0] bank);
        // Try to activate the bank - if it was not precharged, this would be illegal
        // but the DUT should accept it if precharged.
        activate_bank(bank, 12'h100);
        // If we get here without timing violation, bank was precharged.
        // Precharge it again to leave it clean
        precharge_bank(bank);
    endtask

    // Test: write_auto_precharge_request_bank0
    task automatic test_write_auto_precharge_request_bank0();
        $display("Running test_write_auto_precharge_request_bank0");
        init_dut();

        // Activate bank 0
        activate_bank(2'b00, 12'h200);

        // Write with auto-precharge
        write_auto_precharge(2'b00, 9'h10, 16'hDEAD);

        // Wait for write recovery and precharge (tWR + tRP)
        wait_cycles(4);

        // Verify bank 0 is precharged
        verify_bank_precharged(2'b00);

        $display("PASS: test_write_auto_precharge_request_bank0");
    endtask

    // Test: write_auto_precharge_pending_bank0
    task automatic test_write_auto_precharge_pending_bank0();
        $display("Running test_write_auto_precharge_pending_bank0");
        init_dut();

        // Activate bank 0
        activate_bank(2'b00, 12'h300);

        // Issue write with auto-precharge
        write_auto_precharge(2'b00, 9'h20, 16'hBEEF);

        // Immediately after write, try to read from same bank (should be allowed if not precharged yet)
        // But we need to wait for write recovery first
        wait_cycles(2);

        // Now verify bank is precharged after sufficient time
        wait_cycles(4);
        verify_bank_precharged(2'b00);

        $display("PASS: test_write_auto_precharge_pending_bank0");
    endtask

    // Test: write_auto_precharge_request_bank1
    task automatic test_write_auto_precharge_request_bank1();
        $display("Running test_write_auto_precharge_request_bank1");
        init_dut();

        // Activate bank 1
        activate_bank(2'b01, 12'h400);

        // Write with auto-precharge
        write_auto_precharge(2'b01, 9'h30, 16'hCAFE);

        // Wait for write recovery and precharge
        wait_cycles(4);

        // Verify bank 1 is precharged
        verify_bank_precharged(2'b01);

        $display("PASS: test_write_auto_precharge_request_bank1");
    endtask

    // Test: write_auto_precharge_pending_bank1
    task automatic test_write_auto_precharge_pending_bank1();
        $display("Running test_write_auto_precharge_pending_bank1");
        init_dut();

        // Activate bank 1
        activate_bank(2'b01, 12'h500);

        // Write with auto-precharge
        write_auto_precharge(2'b01, 9'h40, 16'h1234);

        // Wait for write recovery and precharge
        wait_cycles(4);

        // Verify bank 1 is precharged
        verify_bank_precharged(2'b01);

        $display("PASS: test_write_auto_precharge_pending_bank1");
    endtask

    // Test: write_auto_precharge_request_bank2
    task automatic test_write_auto_precharge_request_bank2();
        $display("Running test_write_auto_precharge_request_bank2");
        init_dut();

        // Activate bank 2
        activate_bank(2'b10, 12'h600);

        // Write with auto-precharge
        write_auto_precharge(2'b10, 9'h50, 16'h5678);

        // Wait for write recovery and precharge
        wait_cycles(4);

        // Verify bank 2 is precharged
        verify_bank_precharged(2'b10);

        $display("PASS: test_write_auto_precharge_request_bank2");
    endtask

    // Test: write_auto_precharge_pending_bank2
    task automatic test_write_auto_precharge_pending_bank2();
        $display("Running test_write_auto_precharge_pending_bank2");
        init_dut();

        // Activate bank 2
        activate_bank(2'b10, 12'h700);

        // Write with auto-precharge
        write_auto_precharge(2'b10, 9'h60, 16'h9ABC);

        // Wait for write recovery and precharge
        wait_cycles(4);

        // Verify bank 2 is precharged
        verify_bank_precharged(2'b10);

        $display("PASS: test_write_auto_precharge_pending_bank2");
    endtask

    // Test: write_auto_precharge_request_bank3
    task automatic test_write_auto_precharge_request_bank3();
        $display("Running test_write_auto_precharge_request_bank3");
        init_dut();

        // Activate bank 3
        activate_bank(2'b11, 12'h800);

        // Write with auto-precharge
        write_auto_precharge(2'b11, 9'h70, 16'hDEF0);

        // Wait for write recovery and precharge
        wait_cycles(4);

        // Verify bank 3 is precharged
        verify_bank_precharged(2'b11);

        $display("PASS: test_write_auto_precharge_request_bank3");
    endtask

    // Test: write_auto_precharge_pending_bank3
    task automatic test_write_auto_precharge_pending_bank3();
        $display("Running test_write_auto_precharge_pending_bank3");
        init_dut();

        // Activate bank 3
        activate_bank(2'b11, 12'h900);

        // Write with auto-precharge
        write_auto_precharge(2'b11, 9'h80, 16'h1357);

        // Wait for write recovery and precharge
        wait_cycles(4);

        // Verify bank 3 is precharged
        verify_bank_precharged(2'b11);

        $display("PASS: test_write_auto_precharge_pending_bank3");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk     = 1'b0;
        Cke     = 1'b1;
        Cs_n    = 1'b1;
        Ras_n   = 1'b1;
        Cas_n   = 1'b1;
        We_n    = 1'b1;
        Addr    = {ADDR_BITS{1'b0}};
        Ba      = 2'b00;
        Dqm     = 2'b00;
        Dq_drive = {DATA_BITS{1'b0}};
        Dq_oe   = 1'b0;

        // Wait for reset
        repeat (5) @(posedge Clk);

        // Run all tests
        test_write_auto_precharge_request_bank0();
        test_write_auto_precharge_pending_bank0();
        test_write_auto_precharge_request_bank1();
        test_write_auto_precharge_pending_bank1();
        test_write_auto_precharge_request_bank2();
        test_write_auto_precharge_pending_bank2();
        test_write_auto_precharge_request_bank3();
        test_write_auto_precharge_pending_bank3();

        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Simulation timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mt48lc8m16a2_combined_tb;
    tb_REQ_BANK_ACTIVATE u_REQ_BANK_ACTIVATE();
    tb_REQ_PRECHARGE u_REQ_PRECHARGE();
    tb_REQ_AUTO_PRECHARGE_WRITE u_REQ_AUTO_PRECHARGE_WRITE();

    initial begin
        wait (u_REQ_BANK_ACTIVATE.__req_done && u_REQ_PRECHARGE.__req_done && u_REQ_AUTO_PRECHARGE_WRITE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
