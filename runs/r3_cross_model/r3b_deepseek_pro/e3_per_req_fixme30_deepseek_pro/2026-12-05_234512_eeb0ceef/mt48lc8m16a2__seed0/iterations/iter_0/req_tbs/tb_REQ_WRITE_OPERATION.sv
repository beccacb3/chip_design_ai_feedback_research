// Testbench for REQ_WRITE_OPERATION
// Verifies write commands, pipelining, data masking, and auto-precharge
// for the mt48lc8m16a2 SDRAM model.

`timescale 1ns / 100ps

module tb_REQ_WRITE_OPERATION;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // DUT ports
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

    // Testbench control signals
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;  // Output enable for Dq bus
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

    // Clock generation: 100 MHz (10ns period)
    always #5 Clk = ~Clk;

    // Expected memory model (simplified for write verification)
    reg [DATA_BITS-1:0] expected_mem [0:3][0:MEM_SIZES-1]; // 4 banks
    reg [DATA_BITS-1:0] expected_mem_masked [0:3][0:MEM_SIZES-1]; // with mask applied

    // Track active rows per bank
    reg [ADDR_BITS-1:0] active_row [0:3];
    reg                 bank_active [0:3];

    // Mode register tracking
    reg [11:0] mode_reg;
    reg [2:0]  cas_latency;
    reg [2:0]  burst_length;

    // Command pipeline tracking
    typedef enum logic [3:0] {
        CMD_NOP         = 4'b0111,
        CMD_ACTIVATE    = 4'b0011,
        CMD_READ        = 4'b0101,
        CMD_WRITE       = 4'b0100,
        CMD_PRECHARGE   = 4'b0010,
        CMD_REFRESH     = 4'b0001,
        CMD_LOAD_MODE   = 4'b0000
    } cmd_t;

    // Pipeline entry
    typedef struct {
        cmd_t           cmd;
        logic [ADDR_BITS-1:0] addr;
        logic [1:0]     bank;
        logic           auto_precharge;
        logic [DATA_BITS-1:0] write_data;
        logic [1:0]     write_dqm;
    } pipe_entry_t;

    pipe_entry_t pipeline [0:3];
    int         pipe_depth;

    // Task to issue a command
    task issue_command(
        input cmd_t cmd,
        input logic [ADDR_BITS-1:0] addr_in,
        input logic [1:0] bank_in,
        input logic auto_precharge_in = 1'b0,
        input logic [DATA_BITS-1:0] wdata = '0,
        input logic [1:0] wdqm = 2'b00
    );
        // Drive command on next posedge
        @(negedge Clk);
        Cs_n <= 1'b0;
        Ras_n <= cmd[3];
        Cas_n <= cmd[2];
        We_n  <= cmd[1];
        Addr  <= addr_in;
        Ba    <= bank_in;
        Cke   <= 1'b1;
        Dqm   <= wdqm;
        Dq_oe <= 1'b0;
        Dq_drive <= '0;

        // For write commands, drive data on the same cycle
        if (cmd == CMD_WRITE) begin
            Dq_oe <= 1'b1;
            Dq_drive <= wdata;
        end

        // Push into expected pipeline
        if (cmd == CMD_WRITE || cmd == CMD_READ) begin
            if (pipe_depth < 4) begin
                pipeline[pipe_depth].cmd = cmd;
                pipeline[pipe_depth].addr = addr_in;
                pipeline[pipe_depth].bank = bank_in;
                pipeline[pipe_depth].auto_precharge = auto_precharge_in;
                pipeline[pipe_depth].write_data = wdata;
                pipeline[pipe_depth].write_dqm = wdqm;
                pipe_depth++;
            end
        end

        @(posedge Clk);
        // Hold for one cycle, then NOP
        Cs_n <= 1'b1;
        Ras_n <= 1'b1;
        Cas_n <= 1'b1;
        We_n  <= 1'b1;
        Dq_oe <= 1'b0;
        Dq_drive <= '0;
        Dqm   <= 2'b00;
    endtask

    // Task to wait N clock cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task to initialize DUT: power-up, precharge all, load mode register
    task initialize_dut();
        // Power-up sequence: start with NOP, then precharge all
        Cs_n <= 1'b1; Ras_n <= 1'b1; Cas_n <= 1'b1; We_n <= 1'b1;
        Cke <= 1'b1; Dqm <= 2'b00; Dq_oe <= 1'b0;
        Addr <= '0; Ba <= 2'b00;
        wait_cycles(10);

        // Precharge all banks
        issue_command(CMD_PRECHARGE, {1'b1, {(ADDR_BITS-1){1'b0}}}, 2'b00);
        wait_cycles(2); // tRP

        // Load mode register: CAS latency = 2, burst length = 1
        // Mode register format: A[2:0] = burst length (001 = 2, but we want 1 -> 000)
        // A[6:4] = CAS latency (010 = 2)
        // We'll use CAS=2, BL=1
        issue_command(CMD_LOAD_MODE, {2'b00, 2'b00, 3'b010, 2'b00, 3'b000}, 2'b00);
        mode_reg = {2'b00, 2'b00, 3'b010, 2'b00, 3'b000};
        cas_latency = 2;
        burst_length = 1;
        wait_cycles(2); // tMRD

        // Initialize tracking
        pipe_depth = 0;
        for (int b = 0; b < 4; b++) begin
            bank_active[b] = 1'b0;
            active_row[b] = '0;
        end
        // Initialize expected memory to unknown
        for (int b = 0; b < 4; b++) begin
            for (int i = 0; i < MEM_SIZES; i++) begin
                expected_mem[b][i] = 'x;
                expected_mem_masked[b][i] = 'x;
            end
        end
    endtask

    // Task to activate a bank
    task activate_bank(input logic [1:0] bank, input logic [ADDR_BITS-1:0] row);
        issue_command(CMD_ACTIVATE, row, bank);
        bank_active[bank] = 1'b1;
        active_row[bank] = row;
        wait_cycles(2); // tRCD
    endtask

    // Task to precharge a bank
    task precharge_bank(input logic [1:0] bank);
        issue_command(CMD_PRECHARGE, {1'b0, {(ADDR_BITS-1){1'b0}}}, bank);
        bank_active[bank] = 1'b0;
        wait_cycles(2); // tRP
    endtask

    // Task to write data and update expected memory
    task write_and_check(
        input logic [1:0] bank,
        input logic [ADDR_BITS-1:0] col,
        input logic [DATA_BITS-1:0] data,
        input logic [1:0] dqm,
        input logic auto_precharge
    );
        logic [ADDR_BITS-1:0] row;
        logic [DATA_BITS-1:0] expected_data;
        logic [DATA_BITS-1:0] mask;
        int mem_addr;

        row = active_row[bank];
        // Memory address = {row, col[COL_BITS-1:0]}
        mem_addr = (row << COL_BITS) | (col[COL_BITS-1:0]);

        // Calculate expected data with masking
        mask = {8{dqm[1]}, 8{dqm[0]}};
        expected_data = (expected_mem[bank][mem_addr] & mask) | (data & ~mask);

        // Issue write command
        issue_command(CMD_WRITE, col, bank, auto_precharge, data, dqm);

        // Update expected memory
        expected_mem[bank][mem_addr] = expected_data;
        expected_mem_masked[bank][mem_addr] = expected_data;

        // Wait for write to complete (tWR)
        wait_cycles(2);

        // If auto-precharge, mark bank as inactive
        if (auto_precharge) begin
            bank_active[bank] = 1'b0;
            wait_cycles(2); // tRP
        end
    endtask

    // Task to read and verify data
    task read_and_verify(
        input logic [1:0] bank,
        input logic [ADDR_BITS-1:0] col,
        input logic [DATA_BITS-1:0] expected_data,
        input logic auto_precharge
    );
        logic [ADDR_BITS-1:0] row;
        int mem_addr;
        logic [DATA_BITS-1:0] read_data;

        row = active_row[bank];
        mem_addr = (row << COL_BITS) | (col[COL_BITS-1:0]);

        // Issue read command
        issue_command(CMD_READ, col, bank, auto_precharge);

        // Wait for CAS latency
        wait_cycles(cas_latency);

        // Sample data
        read_data = Dq;
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read mismatch: bank=%0d, addr=%0h, expected=%0h, got=%0h",
                   bank, mem_addr, expected_data, read_data);
        end

        // Wait for read to complete
        wait_cycles(1);

        if (auto_precharge) begin
            bank_active[bank] = 1'b0;
            wait_cycles(2); // tRP
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
        Cke = 1; Dqm = 0; Dq_oe = 0; Dq_drive = 0;
        Addr = 0; Ba = 0;

        wait_cycles(5);
        initialize_dut();

        $display("=== Starting REQ_WRITE_OPERATION tests ===");

        // Test 1: write_command - basic write to bank0
        $display("Test 1: write_command");
        activate_bank(2'b00, 12'h100);
        write_and_check(2'b00, 12'h010, 16'hABCD, 2'b00, 1'b0);
        // Read back to verify
        activate_bank(2'b00, 12'h100);
        read_and_verify(2'b00, 12'h010, 16'hABCD, 1'b0);
        precharge_bank(2'b00);

        // Test 2: write_with_auto_precharge
        $display("Test 2: write_with_auto_precharge");
        activate_bank(2'b00, 12'h200);
        write_and_check(2'b00, 12'h020, 16'h1234, 2'b00, 1'b1);
        // Bank should be auto-precharged; re-activate to read
        activate_bank(2'b00, 12'h200);
        read_and_verify(2'b00, 12'h020, 16'h1234, 1'b0);
        precharge_bank(2'b00);

        // Test 3: write_bank0
        $display("Test 3: write_bank0");
        activate_bank(2'b00, 12'h300);
        write_and_check(2'b00, 12'h030, 16'hBEEF, 2'b00, 1'b0);
        read_and_verify(2'b00, 12'h030, 16'hBEEF, 1'b0);
        precharge_bank(2'b00);

        // Test 4: write_bank1
        $display("Test 4: write_bank1");
        activate_bank(2'b01, 12'h400);
        write_and_check(2'b01, 12'h040, 16'hDEAD, 2'b00, 1'b0);
        read_and_verify(2'b01, 12'h040, 16'hDEAD, 1'b0);
        precharge_bank(2'b01);

        // Test 5: write_bank2
        $display("Test 5: write_bank2");
        activate_bank(2'b10, 12'h500);
        write_and_check(2'b10, 12'h050, 16'hCAFE, 2'b00, 1'b0);
        read_and_verify(2'b10, 12'h050, 16'hCAFE, 1'b0);
        precharge_bank(2'b10);

        // Test 6: write_bank3
        $display("Test 6: write_bank3");
        activate_bank(2'b11, 12'h600);
        write_and_check(2'b11, 12'h060, 16'hF00D, 2'b00, 1'b0);
        read_and_verify(2'b11, 12'h060, 16'hF00D, 1'b0);
        precharge_bank(2'b11);

        // Test 7: write_transfer_bank0 - write to one bank, then another, verify isolation
        $display("Test 7: write_transfer_bank0");
        activate_bank(2'b00, 12'h700);
        write_and_check(2'b00, 12'h070, 16'hAAAA, 2'b00, 1'b0);
        precharge_bank(2'b00);
        activate_bank(2'b01, 12'h700);
        write_and_check(2'b01, 12'h070, 16'hBBBB, 2'b00, 1'b0);
        precharge_bank(2'b01);
        // Verify bank0 data unchanged
        activate_bank(2'b00, 12'h700);
        read_and_verify(2'b00, 12'h070, 16'hAAAA, 1'b0);
        precharge_bank(2'b00);
        // Verify bank1 data
        activate_bank(2'b01, 12'h700);
        read_and_verify(2'b01, 12'h070, 16'hBBBB, 1'b0);
        precharge_bank(2'b01);

        // Test 8: write_transfer_bank1
        $display("Test 8: write_transfer_bank1");
        activate_bank(2'b01, 12'h800);
        write_and_check(2'b01, 12'h080, 16'hCCCC, 2'b00, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b10, 12'h800);
        write_and_check(2'b10, 12'h080, 16'hDDDD, 2'b00, 1'b0);
        precharge_bank(2'b10);
        activate_bank(2'b01, 12'h800);
        read_and_verify(2'b01, 12'h080, 16'hCCCC, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b10, 12'h800);
        read_and_verify(2'b10, 12'h080, 16'hDDDD, 1'b0);
        precharge_bank(2'b10);

        // Test 9: write_transfer_bank2
        $display("Test 9: write_transfer_bank2");
        activate_bank(2'b10, 12'h900);
        write_and_check(2'b10, 12'h090, 16'hEEEE, 2'b00, 1'b0);
        precharge_bank(2'b10);
        activate_bank(2'b11, 12'h900);
        write_and_check(2'b11, 12'h090, 16'hFFFF, 2'b00, 1'b0);
        precharge_bank(2'b11);
        activate_bank(2'b10, 12'h900);
        read_and_verify(2'b10, 12'h090, 16'hEEEE, 1'b0);
        precharge_bank(2'b10);
        activate_bank(2'b11, 12'h900);
        read_and_verify(2'b11, 12'h090, 16'hFFFF, 1'b0);
        precharge_bank(2'b11);

        // Test 10: write_transfer_bank3
        $display("Test 10: write_transfer_bank3");
        activate_bank(2'b11, 12'hA00);
        write_and_check(2'b11, 12'h0A0, 16'h1111, 2'b00, 1'b0);
        precharge_bank(2'b11);
        activate_bank(2'b00, 12'hA00);
        write_and_check(2'b00, 12'h0A0, 16'h2222, 2'b00, 1'b0);
        precharge_bank(2'b00);
        activate_bank(2'b11, 12'hA00);
        read_and_verify(2'b11, 12'h0A0, 16'h1111, 1'b0);
        precharge_bank(2'b11);
        activate_bank(2'b00, 12'hA00);
        read_and_verify(2'b00, 12'h0A0, 16'h2222, 1'b0);
        precharge_bank(2'b00);

        // Test 11: write_without_auto_precharge
        $display("Test 11: write_without_auto_precharge");
        activate_bank(2'b00, 12'hB00);
        write_and_check(2'b00, 12'h0B0, 16'h3333, 2'b00, 1'b0);
        // Bank should still be active; read without re-activating
        read_and_verify(2'b00, 12'h0B0, 16'h3333, 1'b0);
        precharge_bank(2'b00);

        // Test 12: write_unmasked
        $display("Test 12: write_unmasked");
        activate_bank(2'b00, 12'hC00);
        // Write initial data
        write_and_check(2'b00, 12'h0C0, 16'hFFFF, 2'b00, 1'b0);
        // Overwrite with unmasked data
        write_and_check(2'b00, 12'h0C0, 16'h0000, 2'b00, 1'b0);
        read_and_verify(2'b00, 12'h0C0, 16'h0000, 1'b0);
        precharge_bank(2'b00);

        // Test 13: write_low_byte_masked
        $display("Test 13: write_low_byte_masked");
        activate_bank(2'b00, 12'hD00);
        // Write initial data
        write_and_check(2'b00, 12'h0D0, 16'hFFFF, 2'b00, 1'b0);
        // Write with low byte masked (DQM[0]=1)
        write_and_check(2'b00, 12'h0D0, 16'h00AA, 2'b01, 1'b0);
        // Expected: high byte = 0x00, low byte = 0xFF (masked)
        read_and_verify(2'b00, 12'h0D0, 16'h00FF, 1'b0);
        precharge_bank(2'b00);

        // Test 14: write_high_byte_masked
        $display("Test 14: write_high_byte_masked");
        activate_bank(2'b00, 12'hE00);
        // Write initial data
        write_and_check(2'b00, 12'h0E0, 16'hFFFF, 2'b00, 1'b0);
        // Write with high byte masked (DQM[1]=1)
        write_and_check(2'b00, 12'h0E0, 16'hAA00, 2'b10, 1'b0);
        // Expected: high byte = 0xFF (masked), low byte = 0x00
        read_and_verify(2'b00, 12'h0E0, 16'hFF00, 1'b0);
        precharge_bank(2'b00);

        // Test 15: write_both_bytes_masked
        $display("Test 15: write_both_bytes_masked");
        activate_bank(2'b00, 12'hF00);
        // Write initial data
        write_and_check(2'b00, 12'h0F0, 16'hAAAA, 2'b00, 1'b0);
        // Write with both bytes masked (DQM=2'b11)
        write_and_check(2'b00, 12'h0F0, 16'h5555, 2'b11, 1'b0);
        // Expected: data unchanged (0xAAAA)
        read_and_verify(2'b00, 12'h0F0, 16'hAAAA, 1'b0);
        precharge_bank(2'b00);

        // Additional corner case: write to different columns in same row
        $display("Test 16: multiple writes to same row");
        activate_bank(2'b01, 12'h110);
        write_and_check(2'b01, 12'h000, 16'hA001, 2'b00, 1'b0);
        write_and_check(2'b01, 12'h001, 16'hA002, 2'b00, 1'b0);
        write_and_check(2'b01, 12'h002, 16'hA003, 2'b00, 1'b0);
        read_and_verify(2'b01, 12'h000, 16'hA001, 1'b0);
        read_and_verify(2'b01, 12'h001, 16'hA002, 1'b0);
        read_and_verify(2'b01, 12'h002, 16'hA003, 1'b0);
        precharge_bank(2'b01);

        // Corner case: write with auto-precharge and verify bank becomes inactive
        $display("Test 17: auto-precharge deactivation check");
        activate_bank(2'b10, 12'h120);
        write_and_check(2'b10, 12'h010, 16'hDEAD, 2'b00, 1'b1);
        // Bank should be inactive now; try to read without activate should fail?
        // Actually, we need to activate again to read
        activate_bank(2'b10, 12'h120);
        read_and_verify(2'b10, 12'h010, 16'hDEAD, 1'b0);
        precharge_bank(2'b10);

        // Corner case: write to max column address
        $display("Test 18: write to max column address");
        activate_bank(2'b11, 12'h130);
        write_and_check(2'b11, {COL_BITS{1'b1}}, 16'hMAXC, 2'b00, 1'b0);
        read_and_verify(2'b11, {COL_BITS{1'b1}}, 16'hMAXC, 1'b0);
        precharge_bank(2'b11);

        // Corner case: write to max row address
        $display("Test 19: write to max row address");
        activate_bank(2'b00, {ADDR_BITS{1'b1}});
        write_and_check(2'b00, 12'h000, 16'hMAXR, 2'b00, 1'b0);
        read_and_verify(2'b00, 12'h000, 16'hMAXR, 1'b0);
        precharge_bank(2'b00);

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Simulation timeout");
    end

endmodule
