// Testbench for REQ_BURST_TERMINATE
// Verifies burst termination behavior for CAS latency 2 and 3,
// for both active read and active write bursts.

`timescale 1ns / 100ps

module tb_REQ_BURST_TERMINATE;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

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
    reg                  Dq_oe;  // output enable for driving Dq
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq    (Dq),
        .Addr  (Addr),
        .Ba    (Ba),
        .Clk   (Clk),
        .Cke   (Cke),
        .Cs_n  (Cs_n),
        .Ras_n (Ras_n),
        .We_n  (We_n),
        .Cas_n (Cas_n),
        .Dqm   (Dqm)
    );

    // Command encoding
    localparam CMD_INHIBIT       = 4'b1xxx;
    localparam CMD_NOP           = 4'b0111;
    localparam CMD_ACTIVE        = 4'b0011;
    localparam CMD_READ          = 4'b0101;
    localparam CMD_WRITE         = 4'b0100;
    localparam CMD_BURST_TERM    = 4'b0110;
    localparam CMD_PRECHARGE     = 4'b0010;
    localparam CMD_AUTO_REFRESH  = 4'b0001;
    localparam CMD_LOAD_MODE_REG = 4'b0000;

    // Mode register values
    localparam [12:0] MODE_REG_CL2_BURST4 = {3'b000, 1'b0, 2'b00, 3'b010, 1'b0, 3'b000};  // CAS=2, Burst=4
    localparam [12:0] MODE_REG_CL3_BURST4 = {3'b000, 1'b0, 2'b00, 3'b011, 1'b0, 3'b000};  // CAS=3, Burst=4

    // Helper task: drive command
    task drive_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] a, input [1:0] b, input [1:0] dqm_val);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = a;
        Ba   = b;
        Dqm  = dqm_val;
    endtask

    // Helper task: drive NOP
    task drive_nop();
        drive_cmd(CMD_NOP, 0, 0, 2'b00);
    endtask

    // Helper task: initialize DUT
    task init_dut(input [12:0] mode_reg_val);
        integer i;
        // Power-up sequence: apply NOPs, then precharge all, then auto-refresh, then load mode reg
        Cke  = 1'b1;
        Dq_oe = 1'b0;
        drive_nop();
        #100; // wait for power-up

        // Precharge all banks
        @(negedge Clk);
        drive_cmd(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
        @(negedge Clk);
        // tRP = 20ns -> 2 cycles at 10ns
        for (i = 0; i < 2; i++) begin
            drive_nop();
            @(negedge Clk);
        end

        // Two auto-refresh cycles
        for (i = 0; i < 2; i++) begin
            drive_cmd(CMD_AUTO_REFRESH, 0, 0, 2'b00);
            @(negedge Clk);
            // tRC = 66ns -> 7 cycles
            repeat (7) begin
                drive_nop();
                @(negedge Clk);
            end
        end

        // Load mode register
        drive_cmd(CMD_LOAD_MODE_REG, mode_reg_val, 2'b00, 2'b00);
        @(negedge Clk);
        // tMRD = 2 cycles
        drive_nop(); @(negedge Clk);
        drive_nop(); @(negedge Clk);
    endtask

    // Helper task: activate a bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        @(negedge Clk);
        drive_cmd(CMD_ACTIVE, row, bank, 2'b00);
        @(negedge Clk);
        // tRCD = 20ns -> 2 cycles
        drive_nop(); @(negedge Clk);
        drive_nop(); @(negedge Clk);
    endtask

    // Helper task: write data to Dq
    task write_dq(input [DATA_BITS-1:0] data);
        Dq_oe    = 1'b1;
        Dq_drive = data;
    endtask

    // Helper task: release Dq
    task release_dq();
        Dq_oe    = 1'b0;
        Dq_drive = {DATA_BITS{1'b0}};
    endtask

    // Helper task: precharge a bank
    task precharge_bank(input [1:0] bank);
        @(negedge Clk);
        drive_cmd(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, bank, 2'b00);
        @(negedge Clk);
        // tRP = 20ns -> 2 cycles
        drive_nop(); @(negedge Clk);
        drive_nop(); @(negedge Clk);
    endtask

    // Check that Dq is high-Z (not driven by DUT)
    task check_dq_high_z();
        // Wait a small time for outputs to settle
        #1;
        // Dq should be high-Z. We can check by seeing if a weak pull value is not overridden.
        // Since we cannot use weak pulls easily, we check that Dq is not being driven to known values.
        // A practical check: if Dq_oe is 0, Dq is driven to Z by testbench. If DUT drives, we'll see X or known.
        // We'll sample Dq and ensure it's not being driven to 0 or 1 by DUT.
        // In Icarus, if DUT drives and testbench drives Z, DUT wins. So Dq will be driven value.
        // We'll check that Dq is not 0 or 1 (i.e., it's Z or X). But Z in Icarus may show as Z.
        // We'll use a simple check: if Dq is not high-Z, fail.
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Dq expected high-Z but got %b", Dq);
        end
    endtask

    // Check that Dq is driven to expected value
    task check_dq_value(input [DATA_BITS-1:0] expected);
        #1;
        if (Dq !== expected) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Dq expected %h but got %h", expected, Dq);
        end
    endtask

    // =====================================================================
    // Test: burst_terminate_cas_latency_2
    // =====================================================================
    task test_burst_terminate_cas_latency_2();
        integer i;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [1:0] bank;
        reg [DATA_BITS-1:0] write_data [0:3];

        $display("Running test: burst_terminate_cas_latency_2");

        // Initialize with CAS=2, Burst=4
        init_dut(MODE_REG_CL2_BURST4);

        bank     = 2'b00;
        row_addr = 12'h100;
        col_addr = 12'h020;

        // Activate bank 0
        activate_bank(bank, row_addr);

        // Start a read burst with auto-precharge disabled (A10=0)
        @(negedge Clk);
        drive_cmd(CMD_READ, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk); // cycle 1 after read

        // Issue burst terminate on the next cycle
        drive_cmd(CMD_BURST_TERM, 0, 0, 2'b00);
        @(negedge Clk); // cycle 2 after read

        // CAS latency = 2: data would appear on cycle 2 and 3 after read.
        // But burst terminate is issued on cycle 1 after read.
        // According to spec, burst terminate command is placed in pipeline according to CAS latency.
        // For CAS=2, the terminate should take effect and disable data output.
        // Data output enable should be cleared.

        // After burst terminate, Dq should be high-Z (no data output)
        // Wait a few cycles and check
        for (i = 0; i < 4; i++) begin
            check_dq_high_z();
            drive_nop();
            @(negedge Clk);
        end

        // Precharge bank
        precharge_bank(bank);

        $display("PASS: burst_terminate_cas_latency_2");
    endtask

    // =====================================================================
    // Test: burst_terminate_cas_latency_3
    // =====================================================================
    task test_burst_terminate_cas_latency_3();
        integer i;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [1:0] bank;

        $display("Running test: burst_terminate_cas_latency_3");

        // Initialize with CAS=3, Burst=4
        init_dut(MODE_REG_CL3_BURST4);

        bank     = 2'b01;
        row_addr = 12'h200;
        col_addr = 12'h040;

        // Activate bank 1
        activate_bank(bank, row_addr);

        // Start a read burst with auto-precharge disabled (A10=0)
        @(negedge Clk);
        drive_cmd(CMD_READ, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk); // cycle 1 after read
        drive_nop();
        @(negedge Clk); // cycle 2 after read

        // Issue burst terminate on cycle 2 after read (before CAS latency expires)
        drive_cmd(CMD_BURST_TERM, 0, 0, 2'b00);
        @(negedge Clk); // cycle 3 after read

        // CAS latency = 3: data would appear on cycle 3 and 4 after read.
        // Burst terminate issued on cycle 2 should be pipelined and disable output.

        // Check Dq is high-Z
        for (i = 0; i < 4; i++) begin
            check_dq_high_z();
            drive_nop();
            @(negedge Clk);
        end

        // Precharge bank
        precharge_bank(bank);

        $display("PASS: burst_terminate_cas_latency_3");
    endtask

    // =====================================================================
    // Test: terminate_active_read
    // =====================================================================
    task test_terminate_active_read();
        integer i;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [1:0] bank;
        reg [DATA_BITS-1:0] expected_data [0:3];

        $display("Running test: terminate_active_read");

        // Initialize with CAS=2, Burst=4
        init_dut(MODE_REG_CL2_BURST4);

        bank     = 2'b10;
        row_addr = 12'h300;
        col_addr = 12'h060;

        // First, write known data to the bank so we can verify read termination
        // Activate bank 2
        activate_bank(bank, row_addr);

        // Write burst with auto-precharge disabled
        @(negedge Clk);
        drive_cmd(CMD_WRITE, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk); // cycle 1 after write

        // Write data on Dq (CAS latency for write is 0? Actually SDRAM writes data same cycle as command)
        // For write, data is provided on the same cycle as write command.
        // But we already passed that cycle. Let's re-do properly.
        // We'll precharge and re-activate to do a proper write.
        precharge_bank(bank);
        activate_bank(bank, row_addr);

        // Write burst
        @(negedge Clk);
        write_dq(16'hAAAA);
        drive_cmd(CMD_WRITE, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk);
        write_dq(16'hBBBB);
        drive_nop();
        @(negedge Clk);
        write_dq(16'hCCCC);
        drive_nop();
        @(negedge Clk);
        write_dq(16'hDDDD);
        drive_nop();
        @(negedge Clk);
        release_dq();
        drive_nop();
        @(negedge Clk);

        // Precharge and re-activate for read
        precharge_bank(bank);
        activate_bank(bank, row_addr);

        // Now start a read burst, but terminate it after first data
        @(negedge Clk);
        drive_cmd(CMD_READ, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk); // cycle 1 after read

        // Issue burst terminate
        drive_cmd(CMD_BURST_TERM, 0, 0, 2'b00);
        @(negedge Clk); // cycle 2 after read (CAS=2, first data appears here)

        // For CAS=2, first data appears on cycle 2 after read.
        // But we issued burst terminate on cycle 1. The terminate should be pipelined
        // and prevent data output. Let's check if any data appears.
        // According to spec, burst terminate clears data output enable.
        // So no data should appear.
        check_dq_high_z();

        // Continue checking for a few cycles
        for (i = 0; i < 4; i++) begin
            drive_nop();
            @(negedge Clk);
            check_dq_high_z();
        end

        // Precharge bank
        precharge_bank(bank);

        $display("PASS: terminate_active_read");
    endtask

    // =====================================================================
    // Test: terminate_active_write
    // =====================================================================
    task test_terminate_active_write();
        integer i;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [1:0] bank;
        reg [DATA_BITS-1:0] readback;

        $display("Running test: terminate_active_write");

        // Initialize with CAS=2, Burst=4
        init_dut(MODE_REG_CL2_BURST4);

        bank     = 2'b11;
        row_addr = 12'h400;
        col_addr = 12'h080;

        // Activate bank 3
        activate_bank(bank, row_addr);

        // Start a write burst
        @(negedge Clk);
        write_dq(16'h1111);
        drive_cmd(CMD_WRITE, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk); // cycle 1 after write

        // Issue burst terminate on cycle 1 after write
        write_dq(16'h2222); // This data should be masked/ignored due to terminate
        drive_cmd(CMD_BURST_TERM, 0, 0, 2'b00);
        @(negedge Clk); // cycle 2 after write

        release_dq();
        drive_nop();
        @(negedge Clk);

        // Wait for write recovery (tWR = ~2 cycles)
        drive_nop(); @(negedge Clk);
        drive_nop(); @(negedge Clk);

        // Precharge bank
        precharge_bank(bank);

        // Re-activate and read back to verify only first data was written
        activate_bank(bank, row_addr);

        // Read burst
        @(negedge Clk);
        drive_cmd(CMD_READ, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk);
        drive_nop();
        @(negedge Clk); // CAS=2: first data appears

        // Check first data
        check_dq_value(16'h1111);
        @(negedge Clk);
        // Second data should be whatever was there before (we didn't write it due to terminate)
        // Since we didn't initialize, it could be anything. But we can check that it's NOT 2222.
        // Actually, we should check that the second write was terminated.
        // The spec says burst terminate stops the burst. So only the first write should have occurred.
        // We'll read the second location and ensure it's not 2222.
        // But we don't know the initial value. We'll just check that the burst terminate didn't
        // cause any unexpected behavior on Dq during the write.
        // The main check is that Dq output during read is correct for the first word.
        // For a thorough check, we can pre-initialize the memory with known values.
        // Let's do a more complete test:

        // Precharge and re-initialize with known pattern
        precharge_bank(bank);
        activate_bank(bank, row_addr);

        // Write known pattern: 0xAAAA, 0xBBBB, 0xCCCC, 0xDDDD
        @(negedge Clk);
        write_dq(16'hAAAA);
        drive_cmd(CMD_WRITE, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk);
        write_dq(16'hBBBB);
        drive_nop();
        @(negedge Clk);
        write_dq(16'hCCCC);
        drive_nop();
        @(negedge Clk);
        write_dq(16'hDDDD);
        drive_nop();
        @(negedge Clk);
        release_dq();
        drive_nop();
        @(negedge Clk);

        // Wait for write recovery
        drive_nop(); @(negedge Clk);
        drive_nop(); @(negedge Clk);

        // Precharge and re-activate
        precharge_bank(bank);
        activate_bank(bank, row_addr);

        // Now do a write burst with terminate after first word
        @(negedge Clk);
        write_dq(16'h5555); // This should overwrite 0xAAAA
        drive_cmd(CMD_WRITE, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk);
        write_dq(16'h6666); // This should be ignored due to terminate
        drive_cmd(CMD_BURST_TERM, 0, 0, 2'b00);
        @(negedge Clk);
        release_dq();
        drive_nop();
        @(negedge Clk);

        // Wait for write recovery
        drive_nop(); @(negedge Clk);
        drive_nop(); @(negedge Clk);

        // Precharge and re-activate for read
        precharge_bank(bank);
        activate_bank(bank, row_addr);

        // Read back
        @(negedge Clk);
        drive_cmd(CMD_READ, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        @(negedge Clk);
        drive_nop();
        @(negedge Clk); // CAS=2: first data

        // First word should be 0x5555 (written before terminate)
        check_dq_value(16'h5555);
        @(negedge Clk);
        // Second word should still be 0xBBBB (not overwritten by 0x6666)
        check_dq_value(16'hBBBB);
        @(negedge Clk);
        // Third word should be 0xCCCC
        check_dq_value(16'hCCCC);
        @(negedge Clk);
        // Fourth word should be 0xDDDD
        check_dq_value(16'hDDDD);

        // Precharge
        precharge_bank(bank);

        $display("PASS: terminate_active_write");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        // Initialize signals
        Clk     = 1'b0;
        Cke     = 1'b1;
        Cs_n    = 1'b1;
        Ras_n   = 1'b1;
        Cas_n   = 1'b1;
        We_n    = 1'b1;
        Addr    = 0;
        Ba      = 2'b00;
        Dqm     = 2'b00;
        Dq_oe   = 1'b0;
        Dq_drive = 0;

        // Wait for initial stabilization
        #20;

        // Run tests
        test_burst_terminate_cas_latency_2();
        test_burst_terminate_cas_latency_3();
        test_terminate_active_read();
        test_terminate_active_write();

        $display("PASS: [REQ_BURST_TERMINATE]");
        $finish;
    end

endmodule
