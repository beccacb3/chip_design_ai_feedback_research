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
    always #5 Clk = ~Clk;  // 100 MHz clock

    // Task: Initialize DUT to a known state
    task automatic init_dut();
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
            repeat(2) @(posedge Clk);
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
            // Wait for tRP
            repeat(3) @(posedge Clk);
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

    // Task: Issue a read command to check bank state indirectly
    // We'll use a read with auto-precharge to verify row address was latched
    task automatic read_with_ap(input [1:0] bank, input [ADDR_BITS-1:0] col_addr, output [DATA_BITS-1:0] data);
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
            // Wait for CAS latency (default 3 after mode reg set, but we haven't set mode reg)
            // The DUT default CAS latency is 3. We'll wait 3 cycles.
            repeat(3) @(posedge Clk);
            data = Dq;
            // Wait for read to complete and auto-precharge to finish
            repeat(5) @(posedge Clk);
        end
    endtask

    // Task: Write data to a specific bank/row/col to set up expected state
    task automatic write_burst(input [1:0] bank, input [ADDR_BITS-1:0] col_addr, input [DATA_BITS-1:0] data);
        begin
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
            // Drive data on next cycle
            @(posedge Clk);
            // Data is driven by testbench, but Dq is inout. We need a driver.
            // For write, DUT samples Dq. We'll use a reg to drive Dq during writes.
            // This requires a tri-state driver in testbench.
            // We'll handle this with a separate driver.
        end
    endtask

    // Dq driver control
    reg [DATA_BITS-1:0] tb_dq_out;
    reg                 tb_dq_oe;  // Output enable for testbench driving Dq

    assign Dq = tb_dq_oe ? tb_dq_out : {DATA_BITS{1'bz}};

    // Task: Write data with proper Dq driving
    task automatic write_data(input [1:0] bank, input [ADDR_BITS-1:0] col_addr, input [DATA_BITS-1:0] data);
        begin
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
            // Drive data
            tb_dq_oe  = 1;
            tb_dq_out = data;
            @(posedge Clk);
            tb_dq_oe  = 0;
            // Wait for write recovery
            repeat(3) @(posedge Clk);
        end
    endtask

    // Task: Set mode register (to ensure predictable CAS latency)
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
            // Wait for tMRD
            repeat(3) @(posedge Clk);
        end
    endtask

    // Task: Verify bank state by reading back data
    // We'll write known data, then read it back. If row was activated correctly, data persists.
    task automatic verify_bank_active(input [1:0] bank, input [ADDR_BITS-1:0] row_addr, input [ADDR_BITS-1:0] col_addr, input [DATA_BITS-1:0] expected_data);
        reg [DATA_BITS-1:0] read_data;
        begin
            // Activate the bank with the row
            activate(bank, row_addr);
            // Write data
            write_data(bank, col_addr, expected_data);
            // Precharge
            precharge_all();
            // Activate again
            activate(bank, row_addr);
            // Read data
            read_with_ap(bank, col_addr, read_data);
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d row activation failed. Expected %h, got %h", bank, expected_data, read_data);
            end
        end
    endtask

    // Main test sequence
    initial begin
        reg [DATA_BITS-1:0] test_data;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [1:0] bank;

        // Initialize
        tb_dq_oe = 0;
        tb_dq_out = 0;
        init_dut();

        // Set mode register: CAS latency 3, burst length 1
        // Mode register format: A2-A0 burst length (001 = 2, but we'll use sequential)
        // For simplicity, set burst length 1 (A2-A0 = 000), CAS latency 3 (A6-A4 = 011)
        set_mode_reg({5'b00000, 3'b011, 4'b0000});  // CAS=3, burst=1

        // Precharge all banks to start from known state
        precharge_all();

        // Test scenarios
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

        // Now test activating an already active bank
        // The specification says activation is only valid when target bank is precharged.
        // We need to verify that activating an already active bank does not corrupt state
        // or cause unexpected behavior. We'll check that the original row data remains intact.

        // Scenario 5: activate_already_active_bank0
        bank = 2'b00;
        row_addr = 12'h500;
        col_addr = 12'h050;
        test_data = 16'hEEEE;
        $display("Test: activate_already_active_bank0");
        // First, activate bank0 with row_addr
        precharge_all();
        activate(bank, row_addr);
        write_data(bank, col_addr, test_data);
        // Now bank0 is active. Try activating again with a different row.
        activate(bank, 12'h600);  // Attempt to activate while active
        // The DUT should ignore or handle this. We'll verify original data is still accessible.
        // Precharge and reactivate with original row to check data integrity.
        precharge_all();
        activate(bank, row_addr);
        read_with_ap(bank, col_addr, test_data);
        if (test_data !== 16'hEEEE) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank0 data corrupted after activating already active bank. Expected %h, got %h", 16'hEEEE, test_data);
        end
        $display("PASS: activate_already_active_bank0");

        // Scenario 6: activate_already_active_bank1
        bank = 2'b01;
        row_addr = 12'h700;
        col_addr = 12'h070;
        test_data = 16'h1111;
        $display("Test: activate_already_active_bank1");
        precharge_all();
        activate(bank, row_addr);
        write_data(bank, col_addr, test_data);
        activate(bank, 12'h800);  // Attempt to activate while active
        precharge_all();
        activate(bank, row_addr);
        read_with_ap(bank, col_addr, test_data);
        if (test_data !== 16'h1111) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank1 data corrupted after activating already active bank. Expected %h, got %h", 16'h1111, test_data);
        end
        $display("PASS: activate_already_active_bank1");

        // Scenario 7: activate_already_active_bank2
        bank = 2'b10;
        row_addr = 12'h900;
        col_addr = 12'h090;
        test_data = 16'h2222;
        $display("Test: activate_already_active_bank2");
        precharge_all();
        activate(bank, row_addr);
        write_data(bank, col_addr, test_data);
        activate(bank, 12'hA00);  // Attempt to activate while active
        precharge_all();
        activate(bank, row_addr);
        read_with_ap(bank, col_addr, test_data);
        if (test_data !== 16'h2222) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank2 data corrupted after activating already active bank. Expected %h, got %h", 16'h2222, test_data);
        end
        $display("PASS: activate_already_active_bank2");

        // Scenario 8: activate_already_active_bank3
        bank = 2'b11;
        row_addr = 12'hB00;
        col_addr = 12'h0B0;
        test_data = 16'h3333;
        $display("Test: activate_already_active_bank3");
        precharge_all();
        activate(bank, row_addr);
        write_data(bank, col_addr, test_data);
        activate(bank, 12'hC00);  // Attempt to activate while active
        precharge_all();
        activate(bank, row_addr);
        read_with_ap(bank, col_addr, test_data);
        if (test_data !== 16'h3333) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank3 data corrupted after activating already active bank. Expected %h, got %h", 16'h3333, test_data);
        end
        $display("PASS: activate_already_active_bank3");

        $display("PASS: [REQ_BANK_ACTIVATE]");
        $finish;
    end

endmodule
