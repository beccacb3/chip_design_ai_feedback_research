// Testbench for REQ_AUTO_REFRESH
// Verifies auto-refresh command recognition and behavior
// for all banks precharged and with an active bank.

`timescale 1ns / 1ps

module tb_REQ_AUTO_REFRESH;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // Testbench signals
    logic                        Clk;
    logic                        Cke;
    logic                        Cs_n;
    logic                        Ras_n;
    logic                        Cas_n;
    logic                        We_n;
    logic [ADDR_BITS - 1 : 0]    Addr;
    logic [1:0]                  Ba;
    logic [1:0]                  Dqm;
    wire  [DATA_BITS - 1 : 0]    Dq;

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

    // Clock generation: 100 MHz (10 ns period)
    initial begin
        Clk = 1'b0;
        forever #5 Clk = ~Clk;
    end

    // Dq driver for write operations
    logic [DATA_BITS - 1 : 0] tb_dq_out;
    logic                     tb_dq_oe; // output enable for testbench driving Dq
    assign Dq = tb_dq_oe ? tb_dq_out : {DATA_BITS{1'bz}};

    // Command encoding
    typedef enum logic [3:0] {
        CMD_NOP             = 4'b0111,
        CMD_ACTIVE          = 4'b0011,
        CMD_READ            = 4'b0101,
        CMD_WRITE           = 4'b0100,
        CMD_PRECHARGE       = 4'b0010,
        CMD_AUTO_REFRESH    = 4'b0001,
        CMD_LOAD_MODE_REG   = 4'b0000
    } sdram_cmd_t;

    // Task to send a command
    task send_cmd(input sdram_cmd_t cmd, input logic [ADDR_BITS-1:0] addr_val = '0,
                  input logic [1:0] ba_val = 2'b00, input logic [1:0] dqm_val = 2'b00);
        @(negedge Clk);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = addr_val;
        Ba   = ba_val;
        Dqm  = dqm_val;
        Cke  = 1'b1;
        tb_dq_oe = 1'b0;
    endtask

    // Task to send NOP
    task send_nop();
        send_cmd(CMD_NOP);
    endtask

    // Task to wait a specified number of clock cycles
    task wait_cycles(input int num_cycles);
        int i;
        for (i = 0; i < num_cycles; i++) begin
            send_nop();
        end
    endtask

    // Task to initialize the DUT with proper SDRAM power-up sequence
    // Per SDRAM spec: precharge all -> 2+ auto-refresh -> load mode register
    task initialize_dut();
        // Apply stable signals with NOP and CKE high for power-up stabilization
        Cke  = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n  = 1'b1;
        Dqm   = 2'b00;
        tb_dq_oe = 1'b0;
        Addr  = '0;
        Ba    = 2'b00;
        repeat(100) @(posedge Clk);

        // Step 1: Precharge all banks (A10=1 for all banks)
        send_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00);
        // Wait tRP = 20 ns minimum, use extra cycles for safety margin
        wait_cycles(5);

        // Step 2: Issue two auto-refresh commands with tRC spacing
        // tRC = 66 ns minimum -> 7 cycles at 10 ns
        send_cmd(CMD_AUTO_REFRESH);
        wait_cycles(8);
        send_cmd(CMD_AUTO_REFRESH);
        wait_cycles(8);

        // Step 3: Load Mode Register: CAS latency = 2, burst length = 1
        // Mode register: A[2:0]=burst length (001=1), A[6:4]=CAS latency (010=2)
        send_cmd(CMD_LOAD_MODE_REG, {5'b0, 3'b010, 1'b0, 3'b001}, 2'b00);
        // Wait tMRD = 2 cycles minimum, use extra for safety
        wait_cycles(4);
    endtask

    // Task to activate a bank
    task activate_bank(input logic [1:0] bank, input logic [ADDR_BITS-1:0] row);
        send_cmd(CMD_ACTIVE, row, bank);
        // Wait tRCD = 20 ns -> 2 cycles minimum, use 3 for safety
        wait_cycles(3);
    endtask

    // Task to precharge a specific bank
    task precharge_bank(input logic [1:0] bank);
        send_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank); // A10=0 for single bank
        // Wait tRP = 20 ns -> 2 cycles minimum, use 3 for safety
        wait_cycles(3);
    endtask

    // Task to precharge all banks
    task precharge_all();
        send_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00); // A10=1 for all banks
        // Wait tRP = 20 ns -> 2 cycles minimum, use 3 for safety
        wait_cycles(3);
    endtask

    // Task to write data to a bank with proper write recovery
    task write_data(input logic [1:0] bank, input logic [COL_BITS-1:0] col,
                    input logic [DATA_BITS-1:0] data, input logic auto_precharge = 1'b0);
        logic [ADDR_BITS-1:0] addr_val;
        addr_val = {1'b0, auto_precharge, col}; // A10 = auto precharge
        send_cmd(CMD_WRITE, addr_val, bank);
        // Drive data on next cycle
        @(negedge Clk);
        tb_dq_oe  = 1'b1;
        tb_dq_out = data;
        Dqm = 2'b00;
        @(negedge Clk);
        tb_dq_oe = 1'b0;
        // Wait for write recovery: tWR = 15 ns minimum -> 2 cycles, use 3 for safety
        wait_cycles(3);
    endtask

    // Task to read data from a bank and return the value
    task read_data(input logic [1:0] bank, input logic [COL_BITS-1:0] col,
                   output logic [DATA_BITS-1:0] read_val,
                   input logic auto_precharge = 1'b0);
        logic [ADDR_BITS-1:0] addr_val;
        addr_val = {1'b0, auto_precharge, col};
        send_cmd(CMD_READ, addr_val, bank);
        // CAS latency = 2, data appears after 2 cycles
        wait_cycles(2);
        // Sample data on the next negedge after CAS latency
        @(negedge Clk);
        read_val = Dq;
        // One more NOP to complete the read burst
        send_nop();
    endtask

    // Task to issue auto-refresh command
    task auto_refresh();
        send_cmd(CMD_AUTO_REFRESH);
    endtask

    // Task to wait for tRC (66 ns -> 7 cycles at 10 ns) after auto-refresh
    task wait_tRC();
        wait_cycles(8);
    endtask

    // =========================================================================
    // Test: refresh_all_banks_precharged
    // Description: Issue auto-refresh when all banks are precharged.
    // Expectation: Command is accepted, no errors, and subsequent operations work.
    // =========================================================================
    task test_refresh_all_banks_precharged();
        logic [DATA_BITS-1:0] read_data_val;
        $display("Running test_refresh_all_banks_precharged...");

        // Initialize DUT (all banks precharged)
        initialize_dut();

        // Issue auto-refresh
        auto_refresh();
        wait_tRC();

        // Verify that we can still activate a bank and write/read after refresh
        activate_bank(2'b00, 12'h100);
        write_data(2'b00, 9'h010, 16'hABCD);
        // Precharge and read back to verify data integrity
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h100);
        read_data(2'b00, 9'h010, read_data_val);
        if (read_data_val !== 16'hABCD) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data integrity failed after auto-refresh with all banks precharged. Expected 16'hABCD, got %h", read_data_val);
        end
        precharge_all();

        $display("PASS: test_refresh_all_banks_precharged");
    endtask

    // =========================================================================
    // Test: refresh_with_active_bank
    // Description: Issue auto-refresh when a bank is active.
    // Expectation: According to SDRAM spec, auto-refresh requires all banks to be
    // precharged. The DUT should either ignore the command or handle it gracefully,
    // but the specification says "support refresh operation subject to bank state
    // and timing constraints." We need to verify that the DUT does not crash and
    // that the active bank's data is preserved (or the command is ignored).
    // We'll test that after an auto-refresh with an active bank, the data in that
    // bank is still accessible and correct.
    // =========================================================================
    task test_refresh_with_active_bank();
        logic [DATA_BITS-1:0] read_data_val;
        $display("Running test_refresh_with_active_bank...");

        // Initialize DUT
        initialize_dut();

        // Activate bank 0 and write data
        activate_bank(2'b00, 12'h200);
        write_data(2'b00, 9'h020, 16'hBEEF);

        // Now bank 0 is still active (we didn't precharge)
        // Issue auto-refresh while bank 0 is active
        auto_refresh();
        wait_tRC();

        // According to the spec, auto-refresh may require all banks precharged.
        // The DUT might have ignored the refresh or auto-precharged.
        // We'll check if we can still read the data back.
        // First, try to precharge bank 0 (it might already be precharged)
        precharge_bank(2'b00);
        // Activate again and read
        activate_bank(2'b00, 12'h200);
        read_data(2'b00, 9'h020, read_data_val);
        if (read_data_val !== 16'hBEEF) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data integrity failed after auto-refresh with active bank. Expected 16'hBEEF, got %h", read_data_val);
        end
        precharge_all();

        $display("PASS: test_refresh_with_active_bank");
    endtask

    // =========================================================================
    // Test: refresh_timing_constraint
    // Description: Verify that after auto-refresh, the DUT respects tRC before
    // accepting another command. We'll issue a refresh, then wait tRC, then
    // verify normal operation.
    // =========================================================================
    task test_refresh_timing_constraint();
        logic [DATA_BITS-1:0] read_data_val;
        $display("Running test_refresh_timing_constraint...");

        initialize_dut();

        // Issue auto-refresh
        auto_refresh();

        // Wait for tRC to complete before issuing any other command
        wait_tRC();

        // Now send a proper activate after tRC
        activate_bank(2'b01, 12'h300);
        write_data(2'b01, 9'h030, 16'hCAFE);
        precharge_bank(2'b01);
        activate_bank(2'b01, 12'h300);
        read_data(2'b01, 9'h030, read_data_val);
        if (read_data_val !== 16'hCAFE) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data integrity failed when testing refresh timing constraint. Expected 16'hCAFE, got %h", read_data_val);
        end
        precharge_all();

        $display("PASS: test_refresh_timing_constraint");
    endtask

    // =========================================================================
    // Test: multiple_refresh_commands
    // Description: Issue multiple auto-refresh commands back-to-back with proper
    // tRC spacing, and verify data integrity.
    // =========================================================================
    task test_multiple_refresh_commands();
        logic [DATA_BITS-1:0] read_data_val;
        $display("Running test_multiple_refresh_commands...");

        initialize_dut();

        // Write data to two different banks
        activate_bank(2'b00, 12'h400);
        write_data(2'b00, 9'h040, 16'h1111);
        precharge_bank(2'b00);

        activate_bank(2'b01, 12'h500);
        write_data(2'b01, 9'h050, 16'h2222);
        precharge_bank(2'b01);

        // Issue two auto-refresh commands with tRC spacing
        auto_refresh();
        wait_tRC();
        auto_refresh();
        wait_tRC();

        // Verify data in both banks
        activate_bank(2'b00, 12'h400);
        read_data(2'b00, 9'h040, read_data_val);
        if (read_data_val !== 16'h1111) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data integrity failed after multiple refreshes for bank 0. Expected 16'h1111, got %h", read_data_val);
        end
        precharge_bank(2'b00);

        activate_bank(2'b01, 12'h500);
        read_data(2'b01, 9'h050, read_data_val);
        if (read_data_val !== 16'h2222) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data integrity failed after multiple refreshes for bank 1. Expected 16'h2222, got %h", read_data_val);
        end
        precharge_bank(2'b01);

        $display("PASS: test_multiple_refresh_commands");
    endtask

    // =========================================================================
    // Test: refresh_during_idle
    // Description: Issue auto-refresh when CKE is high and no other operation
    // is in progress. Verify that the DUT remains functional.
    // =========================================================================
    task test_refresh_during_idle();
        logic [DATA_BITS-1:0] read_data_val;
        $display("Running test_refresh_during_idle...");

        initialize_dut();

        // Idle for a few cycles
        wait_cycles(5);

        // Issue auto-refresh
        auto_refresh();
        wait_tRC();

        // Verify functionality
        activate_bank(2'b10, 12'h600);
        write_data(2'b10, 9'h060, 16'h3333);
        precharge_bank(2'b10);
        activate_bank(2'b10, 12'h600);
        read_data(2'b10, 9'h060, read_data_val);
        if (read_data_val !== 16'h3333) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data integrity failed after refresh during idle. Expected 16'h3333, got %h", read_data_val);
        end
        precharge_all();

        $display("PASS: test_refresh_during_idle");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        Cke  = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n  = 1'b1;
        Addr  = '0;
        Ba    = 2'b00;
        Dqm   = 2'b00;
        tb_dq_oe = 1'b0;
        tb_dq_out = '0;

        // Wait for reset/initialization
        repeat(10) @(posedge Clk);

        // Run tests
        test_refresh_all_banks_precharged();
        test_refresh_with_active_bank();
        test_refresh_timing_constraint();
        test_multiple_refresh_commands();
        test_refresh_during_idle();

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_AUTO_REFRESH]");
        $finish;
    end

endmodule
