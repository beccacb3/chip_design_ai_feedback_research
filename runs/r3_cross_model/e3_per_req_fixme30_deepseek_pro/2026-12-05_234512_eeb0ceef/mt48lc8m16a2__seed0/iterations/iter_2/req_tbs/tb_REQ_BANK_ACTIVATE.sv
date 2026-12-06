// Testbench for REQ_BANK_ACTIVATE
// Verifies that an activate command correctly transitions a bank from
// precharged to active state and latches the row address for each of the
// four banks. Also verifies that activating an already active bank is
// ignored (or handled per spec).

`timescale 1ns / 1ps

module tb_REQ_BANK_ACTIVATE;

    // DUT parameters (must match DUT)
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]            Ba;
    reg                   Clk;
    reg                   Cke;
    reg                   Cs_n;
    reg                   Ras_n;
    reg                   Cas_n;
    reg                   We_n;
    reg  [1:0]            Dqm;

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
        .Cas_n(Cas_n),
        .Ras_n(Ras_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Internal DUT state access via hierarchical paths (for checking)
    // Bank active flags
    wire Act_b0 = dut.Act_b0;
    wire Act_b1 = dut.Act_b1;
    wire Act_b2 = dut.Act_b2;
    wire Act_b3 = dut.Act_b3;

    // Bank precharge flags
    wire Pc_b0 = dut.Pc_b0;
    wire Pc_b1 = dut.Pc_b1;
    wire Pc_b2 = dut.Pc_b2;
    wire Pc_b3 = dut.Pc_b3;

    // Row address registers
    wire [ADDR_BITS-1:0] B0_row_addr = dut.B0_row_addr;
    wire [ADDR_BITS-1:0] B1_row_addr = dut.B1_row_addr;
    wire [ADDR_BITS-1:0] B2_row_addr = dut.B2_row_addr;
    wire [ADDR_BITS-1:0] B3_row_addr = dut.B3_row_addr;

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
            // Apply several cycles with CKE high to stabilize
            repeat(10) @(posedge Clk);
            // Issue precharge all command to ensure all banks are precharged
            precharge_all();
            // Wait for tRP (20ns = 2 clock cycles at 10ns period) plus margin
            repeat(5) @(posedge Clk);
            // Issue a second precharge all to guarantee banks enter precharged state
            // in case the first precharge was ignored due to indeterminate initial state
            precharge_all();
            // Wait for tRP again
            repeat(5) @(posedge Clk);
        end
    endtask

    // Task: Issue a precharge all command
    task automatic precharge_all();
        begin
            @(negedge Clk);
            Cs_n  = 0;
            Ras_n = 0;
            Cas_n = 1;
            We_n  = 0;
            Addr[10] = 1; // Precharge all banks
            Ba    = 2'b00;
            @(posedge Clk);
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            Addr[10] = 0;
        end
    endtask

    // Task: Issue an activate command to a specific bank with a specific row address
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            @(negedge Clk);
            Cs_n  = 0;
            Ras_n = 0;
            Cas_n = 1;
            We_n  = 1;
            Ba    = bank;
            Addr  = row_addr;
            @(posedge Clk);
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
        end
    endtask

    // Task: Wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge Clk);
    endtask

    // Function: Get the active flag for a given bank
    function automatic logic get_active_flag(input [1:0] bank);
        case (bank)
            2'b00: get_active_flag = Act_b0;
            2'b01: get_active_flag = Act_b1;
            2'b10: get_active_flag = Act_b2;
            2'b11: get_active_flag = Act_b3;
            default: get_active_flag = 1'bx;
        endcase
    endfunction

    // Function: Get the precharge flag for a given bank
    function automatic logic get_precharge_flag(input [1:0] bank);
        case (bank)
            2'b00: get_precharge_flag = Pc_b0;
            2'b01: get_precharge_flag = Pc_b1;
            2'b10: get_precharge_flag = Pc_b2;
            2'b11: get_precharge_flag = Pc_b3;
            default: get_precharge_flag = 1'bx;
        endcase
    endfunction

    // Function: Get the row address for a given bank
    function automatic [ADDR_BITS-1:0] get_row_addr(input [1:0] bank);
        case (bank)
            2'b00: get_row_addr = B0_row_addr;
            2'b01: get_row_addr = B1_row_addr;
            2'b10: get_row_addr = B2_row_addr;
            2'b11: get_row_addr = B3_row_addr;
            default: get_row_addr = 'x;
        endcase
    endfunction

    // Task: Check that a bank is active and has the correct row address
    task automatic check_bank_active(input [1:0] bank, input [ADDR_BITS-1:0] expected_row);
        begin
            if (get_active_flag(bank) !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d expected active but is not active", bank);
            end
            if (get_precharge_flag(bank) !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d expected not precharged but precharge flag is set", bank);
            end
            if (get_row_addr(bank) !== expected_row) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d row address mismatch. Expected %h, got %h",
                       bank, expected_row, get_row_addr(bank));
            end
        end
    endtask

    // Task: Check that a bank is precharged (not active)
    task automatic check_bank_precharged(input [1:0] bank);
        begin
            if (get_active_flag(bank) !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d expected precharged but is active", bank);
            end
            if (get_precharge_flag(bank) !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d expected precharged but precharge flag is not set", bank);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        init_dut();

        // Verify all banks are precharged after init
        check_bank_precharged(2'b00);
        check_bank_precharged(2'b01);
        check_bank_precharged(2'b10);
        check_bank_precharged(2'b11);

        // Test scenarios: activate each bank from precharged state
        // Activate bank 0
        activate_bank(2'b00, 12'hAAA);
        wait_cycles(1);
        check_bank_active(2'b00, 12'hAAA);
        check_bank_precharged(2'b01);
        check_bank_precharged(2'b10);
        check_bank_precharged(2'b11);

        // Activate bank 1
        activate_bank(2'b01, 12'hBBB);
        wait_cycles(1);
        check_bank_active(2'b00, 12'hAAA);
        check_bank_active(2'b01, 12'hBBB);
        check_bank_precharged(2'b10);
        check_bank_precharged(2'b11);

        // Activate bank 2
        activate_bank(2'b10, 12'hCCC);
        wait_cycles(1);
        check_bank_active(2'b00, 12'hAAA);
        check_bank_active(2'b01, 12'hBBB);
        check_bank_active(2'b10, 12'hCCC);
        check_bank_precharged(2'b11);

        // Activate bank 3
        activate_bank(2'b11, 12'hDDD);
        wait_cycles(1);
        check_bank_active(2'b00, 12'hAAA);
        check_bank_active(2'b01, 12'hBBB);
        check_bank_active(2'b10, 12'hCCC);
        check_bank_active(2'b11, 12'hDDD);

        // Test scenarios: activate already active banks (should be ignored or handled)
        // Try to activate bank 0 again with a different row address
        activate_bank(2'b00, 12'h111);
        wait_cycles(1);
        // Bank 0 should still be active with the original row address (AAA)
        // According to spec, activation is only valid when target bank is precharged.
        // So the state should remain unchanged.
        check_bank_active(2'b00, 12'hAAA);
        check_bank_active(2'b01, 12'hBBB);
        check_bank_active(2'b10, 12'hCCC);
        check_bank_active(2'b11, 12'hDDD);

        // Try to activate bank 1 again
        activate_bank(2'b01, 12'h222);
        wait_cycles(1);
        check_bank_active(2'b00, 12'hAAA);
        check_bank_active(2'b01, 12'hBBB);
        check_bank_active(2'b10, 12'hCCC);
        check_bank_active(2'b11, 12'hDDD);

        // Try to activate bank 2 again
        activate_bank(2'b10, 12'h333);
        wait_cycles(1);
        check_bank_active(2'b00, 12'hAAA);
        check_bank_active(2'b01, 12'hBBB);
        check_bank_active(2'b10, 12'hCCC);
        check_bank_active(2'b11, 12'hDDD);

        // Try to activate bank 3 again
        activate_bank(2'b11, 12'h444);
        wait_cycles(1);
        check_bank_active(2'b00, 12'hAAA);
        check_bank_active(2'b01, 12'hBBB);
        check_bank_active(2'b10, 12'hCCC);
        check_bank_active(2'b11, 12'hDDD);

        // All checks passed
        $display("PASS: [REQ_BANK_ACTIVATE]");
        $finish;
    end

endmodule
