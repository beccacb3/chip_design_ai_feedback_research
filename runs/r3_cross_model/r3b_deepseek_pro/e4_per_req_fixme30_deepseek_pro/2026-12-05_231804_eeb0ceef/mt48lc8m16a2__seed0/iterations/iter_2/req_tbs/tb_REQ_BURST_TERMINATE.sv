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
    // CAS latency=2, burst length=4, sequential, full page reserved
    localparam [12:0] MODE_REG_CL2_BURST4 = {3'b000, 1'b0, 2'b00, 3'b010, 1'b0, 3'b000};
    // CAS latency=3, burst length=4, sequential, full page reserved
    localparam [12:0] MODE_REG_CL3_BURST4 = {3'b000, 1'b0, 2'b00, 3'b011, 1'b0, 3'b000};

    // Timing parameters (in ns)
    localparam real T_RP  = 20.0;  // Precharge command period
    localparam real T_RCD = 20.0;  // Active to read/write delay
    localparam real T_RC  = 66.0;  // Auto refresh cycle time
    localparam real T_MRD = 15.0;  // Mode register set command period (use 15ns for safety)
    localparam real T_WR  = 15.0;  // Write recovery time

    // Convert timing to clock cycles (10ns period) with margin
    localparam integer NOP_RP  = 3;  // tRP / 10ns + margin
    localparam integer NOP_RCD = 3;  // tRCD / 10ns + margin
    localparam integer NOP_RC  = 8;  // tRC / 10ns + margin
    localparam integer NOP_MRD = 3;  // tMRD / 10ns + margin
    localparam integer NOP_WR  = 3;  // tWR / 10ns + margin

    // Helper: wait for N rising edges of Clk
    // After driving a command at negedge, this waits N full cycles
    // by waiting for N rising edges from the current time.
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
        end
    endtask

    // Helper: drive command with setup before posedge
    // Commands are driven at negedge to provide setup time before the next posedge
    task drive_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] a, input [1:0] b, input [1:0] dqm_val);
        @(negedge Clk);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = a;
        Ba   = b;
        Dqm  = dqm_val;
    endtask

    // Helper: drive NOP
    task drive_nop();
        drive_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
    endtask

    // Helper: initialize DUT with power-up sequence
    // Follows standard SDRAM initialization:
    // 1. Apply power with CKE high, all commands NOP
    // 2. Wait 200us (simulated as 200ns for RTL)
    // 3. Precharge all banks
    // 4. Two auto-refresh cycles
    // 5. Load mode register
    task init_dut(input [12:0] mode_reg_val);
        integer i;
        // Apply stable signals before clock starts
        Cke   = 1'b1;
        Cs_n  = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n  = 1'b1;
        Addr  = {ADDR_BITS{1'b0}};
        Ba    = 2'b00;
        Dqm   = 2'b00;
        Dq_oe = 1'b0;

        // Wait 200ns for power-up stabilization with NOPs
        // Drive NOPs during this period to keep DUT in idle state
        repeat (20) begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            @(posedge Clk);
        end

        // Precharge all banks (A10=1)
        drive_cmd(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
        wait_cycles(NOP_RP);

        // Two auto-refresh cycles with proper spacing
        for (i = 0; i < 2; i++) begin
            drive_cmd(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
            wait_cycles(NOP_RC);
        end

        // Load mode register
        drive_cmd(CMD_LOAD_MODE_REG, {3'b000, mode_reg_val[9:0]}, 2'b00, 2'b00);
        wait_cycles(NOP_MRD);
    endtask

    // Helper: activate a bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        drive_cmd(CMD_ACTIVE, row, bank, 2'b00);
        wait_cycles(NOP_RCD);
    endtask

    // Helper: precharge a specific bank
    task precharge_bank(input [1:0] bank);
        drive_cmd(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, bank, 2'b00);
        wait_cycles(NOP_RP);
    endtask

    // Helper: precharge all banks
    task precharge_all();
        drive_cmd(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
        wait_cycles(NOP_RP);
    endtask

    // Helper: write data to Dq
    task write_dq(input [DATA_BITS-1:0] data);
        Dq_oe    = 1'b1;
        Dq_drive = data;
    endtask

    // Helper: release Dq
    task release_dq();
        Dq_oe    = 1'b0;
        Dq_drive = {DATA_BITS{1'b0}};
    endtask

    // Helper: wait for write recovery before precharge
    task wait_write_recovery();
        wait_cycles(NOP_WR);
    endtask

    // Check that Dq is high-Z (not driven by DUT)
    task check_dq_high_z();
        #1;
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Dq expected high-Z but got %h", Dq);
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
    // Verifies that burst terminate issued during CAS=2 read burst
    // disables data output.
    // =====================================================================
    task test_burst_terminate_cas_latency_2();
        integer i;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [1:0] bank;

        $display("Running test: burst_terminate_cas_latency_2");

        // Initialize with CAS=2, Burst=4
        init_dut(MODE_REG_CL2_BURST4);

        bank     = 2'b00;
        row_addr = 12'h100;
        col_addr = 12'h020;

        // Activate bank 0
        activate_bank(bank, row_addr);

        // Start a read burst with auto-precharge disabled (A10=0)
        drive_cmd(CMD_READ, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);

        // Issue burst terminate on the next cycle (cycle 1 after read)
        drive_cmd(CMD_BURST_TERM, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);

        // CAS latency = 2: data would appear on cycles 2 and 3 after read.
        // Burst terminate issued on cycle 1 should be pipelined and disable output.
        // Wait several cycles and verify Dq remains high-Z
        for (i = 0; i < 6; i++) begin
            check_dq_high_z();
            drive_nop();
            wait_cycles(1);
        end

        // Precharge bank
        precharge_bank(bank);

        $display("PASS: burst_terminate_cas_latency_2");
    endtask

    // =====================================================================
    // Test: burst_terminate_cas_latency_3
    // Verifies that burst terminate issued during CAS=3 read burst
    // disables data output.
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
        drive_cmd(CMD_READ, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);

        // Wait one cycle, then issue burst terminate on cycle 2 after read
        drive_nop();
        wait_cycles(1);
        drive_cmd(CMD_BURST_TERM, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);

        // CAS latency = 3: data would appear on cycles 3 and 4 after read.
        // Burst terminate issued on cycle 2 should be pipelined and disable output.
        // Wait several cycles and verify Dq remains high-Z
        for (i = 0; i < 6; i++) begin
            check_dq_high_z();
            drive_nop();
            wait_cycles(1);
        end

        // Precharge bank
        precharge_bank(bank);

        $display("PASS: burst_terminate_cas_latency_3");
    endtask

    // =====================================================================
    // Test: terminate_active_read
    // Verifies that burst terminate during an active read burst
    // stops data output. First writes known data, then reads and
    // terminates, verifying no data appears.
    // =====================================================================
    task test_terminate_active_read();
        integer i;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [1:0] bank;

        $display("Running test: terminate_active_read");

        // Initialize with CAS=2, Burst=4
        init_dut(MODE_REG_CL2_BURST4);

        bank     = 2'b10;
        row_addr = 12'h300;
        col_addr = 12'h060;

        // Activate bank 2
        activate_bank(bank, row_addr);

        // Write known data pattern to the bank
        // Write burst with auto-precharge disabled (A10=0)
        drive_cmd(CMD_WRITE, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        write_dq(16'hAAAA);
        wait_cycles(1);

        drive_nop();
        write_dq(16'hBBBB);
        wait_cycles(1);

        drive_nop();
        write_dq(16'hCCCC);
        wait_cycles(1);

        drive_nop();
        write_dq(16'hDDDD);
        wait_cycles(1);

        release_dq();
        drive_nop();
        wait_cycles(1);

        // Wait for write recovery before precharge
        wait_write_recovery();

        // Precharge and re-activate for read
        precharge_bank(bank);
        activate_bank(bank, row_addr);

        // Start a read burst, but terminate it after the command
        drive_cmd(CMD_READ, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);

        // Issue burst terminate on the next cycle (cycle 1 after read)
        drive_cmd(CMD_BURST_TERM, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);

        // CAS=2: first data would appear on cycle 2 after read.
        // Burst terminate should prevent any data output.
        for (i = 0; i < 6; i++) begin
            check_dq_high_z();
            drive_nop();
            wait_cycles(1);
        end

        // Precharge bank
        precharge_bank(bank);

        $display("PASS: terminate_active_read");
    endtask

    // =====================================================================
    // Test: terminate_active_write
    // Verifies that burst terminate during an active write burst
    // stops the write operation. Only data before terminate is written.
    // =====================================================================
    task test_terminate_active_write();
        integer i;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [1:0] bank;

        $display("Running test: terminate_active_write");

        // Initialize with CAS=2, Burst=4
        init_dut(MODE_REG_CL2_BURST4);

        bank     = 2'b11;
        row_addr = 12'h400;
        col_addr = 12'h080;

        // Activate bank 3
        activate_bank(bank, row_addr);

        // First, write a known pattern to establish baseline
        drive_cmd(CMD_WRITE, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        write_dq(16'hAAAA);
        wait_cycles(1);

        drive_nop();
        write_dq(16'hBBBB);
        wait_cycles(1);

        drive_nop();
        write_dq(16'hCCCC);
        wait_cycles(1);

        drive_nop();
        write_dq(16'hDDDD);
        wait_cycles(1);

        release_dq();
        drive_nop();
        wait_cycles(1);

        // Wait for write recovery
        wait_write_recovery();

        // Precharge and re-activate
        precharge_bank(bank);
        activate_bank(bank, row_addr);

        // Now do a write burst with terminate after first word
        drive_cmd(CMD_WRITE, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);
        write_dq(16'h5555); // This should overwrite 0xAAAA
        wait_cycles(1);

        // Issue burst terminate on cycle 1 after write
        // The data on Dq during terminate should be ignored
        write_dq(16'h6666);
        drive_cmd(CMD_BURST_TERM, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        wait_cycles(1);

        release_dq();
        drive_nop();
        wait_cycles(1);

        // Wait for write recovery
        wait_write_recovery();

        // Precharge and re-activate for read verification
        precharge_bank(bank);
        activate_bank(bank, row_addr);

        // Read back the burst
        drive_cmd(CMD_READ, {1'b0, col_addr[ADDR_BITS-2:0]}, bank, 2'b00);

        // CAS=2: first data appears on cycle 2 after read
        drive_nop();
        wait_cycles(1);

        // Cycle 2 after read: first data word
        check_dq_value(16'h5555); // Should be the written value before terminate
        drive_nop();
        wait_cycles(1);

        // Cycle 3 after read: second data word
        // Should still be 0xBBBB (not overwritten by 0x6666 due to terminate)
        check_dq_value(16'hBBBB);
        drive_nop();
        wait_cycles(1);

        // Cycle 4 after read: third data word
        check_dq_value(16'hCCCC);
        drive_nop();
        wait_cycles(1);

        // Cycle 5 after read: fourth data word
        check_dq_value(16'hDDDD);
        drive_nop();
        wait_cycles(1);

        // Precharge bank
        precharge_bank(bank);

        $display("PASS: terminate_active_write");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        // Initialize signals
        Clk      = 1'b0;
        Cke      = 1'b1;
        Cs_n     = 1'b1;
        Ras_n    = 1'b1;
        Cas_n    = 1'b1;
        We_n     = 1'b1;
        Addr     = {ADDR_BITS{1'b0}};
        Ba       = 2'b00;
        Dqm      = 2'b00;
        Dq_oe    = 1'b0;
        Dq_drive = {DATA_BITS{1'b0}};

        // Run tests
        test_burst_terminate_cas_latency_2();
        test_burst_terminate_cas_latency_3();
        test_terminate_active_read();
        test_terminate_active_write();

        $display("PASS: [REQ_BURST_TERMINATE]");
        $finish;
    end

endmodule
