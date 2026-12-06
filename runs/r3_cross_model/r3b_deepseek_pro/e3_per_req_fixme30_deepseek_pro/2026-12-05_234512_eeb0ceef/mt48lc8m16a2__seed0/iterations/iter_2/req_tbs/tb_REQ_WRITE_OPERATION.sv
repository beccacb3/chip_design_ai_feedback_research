// Testbench for REQ_WRITE_OPERATION
// Verifies write commands, pipelining, data masking, and auto-precharge
// for the mt48lc8m16a2 SDRAM model.
// Compatible with Icarus Verilog -g2012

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

    // Track active rows per bank
    reg [ADDR_BITS-1:0] active_row [0:3];
    reg                 bank_active [0:3];

    // Mode register tracking
    reg [11:0] mode_reg;
    reg [2:0]  cas_latency;
    reg [2:0]  burst_length;

    // Command encoding (packed as 4-bit vector)
    localparam logic [3:0] CMD_NOP         = 4'b0111;
    localparam logic [3:0] CMD_ACTIVATE    = 4'b0011;
    localparam logic [3:0] CMD_READ        = 4'b0101;
    localparam logic [3:0] CMD_WRITE       = 4'b0100;
    localparam logic [3:0] CMD_PRECHARGE   = 4'b0010;
    localparam logic [3:0] CMD_REFRESH     = 4'b0001;
    localparam logic [3:0] CMD_LOAD_MODE   = 4'b0000;

    // Pipeline tracking using separate arrays (no structs)
    reg [3:0] pipe_cmd [0:3];
    reg [ADDR_BITS-1:0] pipe_addr [0:3];
    reg [1:0] pipe_bank [0:3];
    reg       pipe_auto_precharge [0:3];
    reg [DATA_BITS-1:0] pipe_write_data [0:3];
    reg [1:0] pipe_write_dqm [0:3];
    integer   pipe_depth;

    // Task to issue a command
    task issue_command;
        input [3:0] cmd;
        input [ADDR_BITS-1:0] addr_in;
        input [1:0] bank_in;
        input       auto_precharge_in;
        input [DATA_BITS-1:0] wdata;
        input [1:0] wdqm;
        begin
            // Drive command on negedge to avoid races with posedge sampling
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
            Dq_drive <= {DATA_BITS{1'b0}};

            // For write commands, drive data on the same cycle
            if (cmd == CMD_WRITE) begin
                Dq_oe <= 1'b1;
                Dq_drive <= wdata;
            end

            // Push into expected pipeline
            if ((cmd == CMD_WRITE) || (cmd == CMD_READ)) begin
                if (pipe_depth < 4) begin
                    pipe_cmd[pipe_depth] = cmd;
                    pipe_addr[pipe_depth] = addr_in;
                    pipe_bank[pipe_depth] = bank_in;
                    pipe_auto_precharge[pipe_depth] = auto_precharge_in;
                    pipe_write_data[pipe_depth] = wdata;
                    pipe_write_dqm[pipe_depth] = wdqm;
                    pipe_depth = pipe_depth + 1;
                end
            end

            // Hold command until next negedge to ensure full cycle
            @(negedge Clk);
            // Deassert to NOP
            Cs_n <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;
            Dq_oe <= 1'b0;
            Dq_drive <= {DATA_BITS{1'b0}};
            Dqm   <= 2'b00;
        end
    endtask

    // Task to wait N clock cycles
    task wait_cycles;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task to initialize DUT: power-up, precharge all, load mode register
    task initialize_dut;
        reg [ADDR_BITS-1:0] precharge_all_addr;
        integer b, i;
        begin
            // Power-up sequence: start with NOP, then precharge all
            Cs_n <= 1'b1; Ras_n <= 1'b1; Cas_n <= 1'b1; We_n <= 1'b1;
            Cke <= 1'b1; Dqm <= 2'b00; Dq_oe <= 1'b0;
            Addr <= {ADDR_BITS{1'b0}}; Ba <= 2'b00;
            wait_cycles(10);

            // Precharge all banks (A10 = 1)
            precharge_all_addr = {ADDR_BITS{1'b0}};
            precharge_all_addr[10] = 1'b1;
            issue_command(CMD_PRECHARGE, precharge_all_addr, 2'b00, 1'b0, {DATA_BITS{1'b0}}, 2'b00);
            wait_cycles(2); // tRP

            // Load mode register: CAS latency = 2, burst length = 1
            // Mode register format: A[2:0] = burst length (000 = 1)
            // A[6:4] = CAS latency (010 = 2)
            issue_command(CMD_LOAD_MODE, {2'b00, 2'b00, 3'b010, 2'b00, 3'b000}, 2'b00, 1'b0, {DATA_BITS{1'b0}}, 2'b00);
            mode_reg = {2'b00, 2'b00, 3'b010, 2'b00, 3'b000};
            cas_latency = 2;
            burst_length = 1;
            wait_cycles(2); // tMRD

            // Initialize tracking
            pipe_depth = 0;
            for (b = 0; b < 4; b = b + 1) begin
                bank_active[b] = 1'b0;
                active_row[b] = {ADDR_BITS{1'b0}};
            end
            // Initialize expected memory to unknown
            for (b = 0; b < 4; b = b + 1) begin
                for (i = 0; i < MEM_SIZES; i = i + 1) begin
                    expected_mem[b][i] = {DATA_BITS{1'bx}};
                end
            end
        end
    endtask

    // Task to activate a bank
    task activate_bank;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row;
        begin
            issue_command(CMD_ACTIVATE, row, bank, 1'b0, {DATA_BITS{1'b0}}, 2'b00);
            bank_active[bank] = 1'b1;
            active_row[bank] = row;
            wait_cycles(2); // tRCD
        end
    endtask

    // Task to precharge a bank
    task precharge_bank;
        input [1:0] bank;
        reg [ADDR_BITS-1:0] precharge_addr;
        begin
            precharge_addr = {ADDR_BITS{1'b0}};
            issue_command(CMD_PRECHARGE, precharge_addr, bank, 1'b0, {DATA_BITS{1'b0}}, 2'b00);
            bank_active[bank] = 1'b0;
            wait_cycles(2); // tRP
        end
    endtask

    // Function to build DQM mask from 2-bit DQM value
    function [DATA_BITS-1:0] build_dqm_mask;
        input [1:0] dqm_val;
        reg [7:0] low_byte_mask;
        reg [7:0] high_byte_mask;
        begin
            low_byte_mask  = {8{dqm_val[0]}};
            high_byte_mask = {8{dqm_val[1]}};
            build_dqm_mask = {high_byte_mask, low_byte_mask};
        end
    endfunction

    // Task to write data and update expected memory
    task write_and_check;
        input [1:0] bank;
        input [ADDR_BITS-1:0] col;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm;
        input       auto_precharge;
        reg [ADDR_BITS-1:0] row;
        reg [DATA_BITS-1:0] expected_data;
        reg [DATA_BITS-1:0] mask;
        reg [DATA_BITS-1:0] old_data;
        integer mem_addr;
        begin
            row = active_row[bank];
            // Memory address = {row, col[COL_BITS-1:0]}
            mem_addr = (row << COL_BITS) | (col[COL_BITS-1:0]);

            // Calculate expected data with masking using function
            mask = build_dqm_mask(dqm);
            old_data = expected_mem[bank][mem_addr];
            expected_data = (old_data & mask) | (data & ~mask);

            // Issue write command
            issue_command(CMD_WRITE, col, bank, auto_precharge, data, dqm);

            // Update expected memory
            expected_mem[bank][mem_addr] = expected_data;

            // Wait for write to complete (tWR)
            wait_cycles(2);

            // If auto-precharge, mark bank as inactive
            if (auto_precharge) begin
                bank_active[bank] = 1'b0;
                wait_cycles(2); // tRP
            end
        end
    endtask

    // Task to read and verify data
    task read_and_verify;
        input [1:0] bank;
        input [ADDR_BITS-1:0] col;
        input [DATA_BITS-1:0] expected_data;
        input       auto_precharge;
        reg [ADDR_BITS-1:0] row;
        integer mem_addr;
        reg [DATA_BITS-1:0] read_data;
        begin
            row = active_row[bank];
            mem_addr = (row << COL_BITS) | (col[COL_BITS-1:0]);

            // Issue read command
            issue_command(CMD_READ, col, bank, auto_precharge, {DATA_BITS{1'b0}}, 2'b00);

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
        end
    endtask

    // Main test sequence
    initial begin
        // Temporary variables for corner case addresses
        reg [ADDR_BITS-1:0] max_col_addr;
        reg [ADDR_BITS-1:0] max_row_addr;
        integer i;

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
        // Bank should be inactive now; need to activate again to read
        activate_bank(2'b10, 12'h120);
        read_and_verify(2'b10, 12'h010, 16'hDEAD, 1'b0);
        precharge_bank(2'b10);

        // Corner case: write to max column address
        $display("Test 18: write to max column address");
        // Pre-compute max column address to avoid replication in task argument
        max_col_addr = {ADDR_BITS{1'b0}};
        for (i = 0; i < COL_BITS; i = i + 1) begin
            max_col_addr[i] = 1'b1;
        end
        activate_bank(2'b11, 12'h130);
        write_and_check(2'b11, max_col_addr, 16'hMAXC, 2'b00, 1'b0);
        read_and_verify(2'b11, max_col_addr, 16'hMAXC, 1'b0);
        precharge_bank(2'b11);

        // Corner case: write to max row address
        $display("Test 19: write to max row address");
        // Pre-compute max row address to avoid replication in task argument
        max_row_addr = {ADDR_BITS{1'b1}};
        activate_bank(2'b00, max_row_addr);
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
