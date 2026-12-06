`timescale 1ns / 1ps

module tb_REQ_BANK_ACTIVATE;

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
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d row activation failed. Expected %h, got %h",
                       bank, expected_data, read_data);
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
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank%0d data corrupted after activating already active bank. Expected %h, got %h",
                       bank, test_data, read_data);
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
        $finish;
    end

endmodule
