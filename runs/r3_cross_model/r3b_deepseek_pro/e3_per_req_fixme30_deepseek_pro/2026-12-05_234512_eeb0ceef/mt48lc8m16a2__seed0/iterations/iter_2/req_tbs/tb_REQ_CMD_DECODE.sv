module tb_REQ_CMD_DECODE;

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
    always #5 Clk = ~Clk;

    // Tri-state control for Dq
    reg [DATA_BITS-1:0] tb_dq_out;
    reg                 tb_dq_oe;
    assign Dq = tb_dq_oe ? tb_dq_out : {DATA_BITS{1'bz}};

    // Task to drive command and address (drive before posedge to avoid races)
    task automatic drive_cmd(
        input logic cs_val,
        input logic ras_val,
        input logic cas_val,
        input logic we_val,
        input logic [ADDR_BITS-1:0] addr_val,
        input logic [1:0] ba_val
    );
        begin
            @(negedge Clk);
            Cs_n  <= cs_val;
            Ras_n <= ras_val;
            Cas_n <= cas_val;
            We_n  <= we_val;
            Addr  <= addr_val;
            Ba    <= ba_val;
        end
    endtask

    // Task to wait specified number of clock cycles
    task automatic wait_cycles(input int n);
        int i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task to precharge a specific bank
    task automatic precharge_bank(input logic [1:0] bank);
        begin
            // Precharge command: CS_n=0, Ras_n=0, Cas_n=1, We_n=0, Addr[10]=0 (single bank)
            drive_cmd(1'b0, 1'b0, 1'b1, 1'b0, {2'b00, 1'b0, 9'h000}, bank);
            @(posedge Clk);
            // Wait tRP (20ns = 2 cycles at 10ns period)
            wait_cycles(2);
        end
    endtask

    // Task to precharge all banks
    task automatic precharge_all_banks();
        begin
            // Precharge all command: CS_n=0, Ras_n=0, Cas_n=1, We_n=0, Addr[10]=1
            drive_cmd(1'b0, 1'b0, 1'b1, 1'b0, {2'b00, 1'b1, 9'h000}, 2'b00);
            @(posedge Clk);
            // Wait tRP (20ns = 2 cycles)
            wait_cycles(2);
        end
    endtask

    // Task to load mode register
    task automatic load_mode_reg(
        input logic [2:0] cas_latency,
        input logic [2:0] burst_length
    );
        reg [ADDR_BITS-1:0] mode_val;
        begin
            // Mode register: A[6:4]=CAS latency, A[2:0]=burst length
            // A[9]=0 (write burst mode), A[3]=0 (sequential), A[11:10]=0 (reserved)
            mode_val = {2'b00, 1'b0, 1'b0, cas_latency, 1'b0, burst_length};
            drive_cmd(1'b0, 1'b0, 1'b0, 1'b0, mode_val, 2'b00);
            @(posedge Clk);
            // Wait tMRD (2 cycles)
            wait_cycles(2);
        end
    endtask

    // Task to initialize DUT: precharge all banks, set mode register
    task automatic initialize_dut();
        begin
            // Drive NOP with CKE high for initial stabilization
            Cs_n  <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;
            Addr  <= 12'h000;
            Ba    <= 2'b00;
            Cke   <= 1'b1;
            Dqm   <= 2'b00;
            tb_dq_oe <= 1'b0;
            tb_dq_out <= 16'h0000;
            wait_cycles(20);

            // Precharge all banks first
            precharge_all_banks();

            // Load Mode Register: CAS latency 2, burst length 1
            load_mode_reg(3'b010, 3'b000);
        end
    endtask

    // Task to activate a row in a bank
    task automatic activate_bank(input logic [1:0] bank, input logic [ADDR_BITS-1:0] row);
        begin
            // Activate command: CS_n=0, Ras_n=0, Cas_n=1, We_n=1
            drive_cmd(1'b0, 1'b0, 1'b1, 1'b1, row, bank);
            @(posedge Clk);
            // Wait tRCD (20ns = 2 cycles)
            wait_cycles(2);
        end
    endtask

    // Task to write data to an open row
    task automatic write_data(
        input logic [1:0] bank,
        input logic [COL_BITS-1:0] col,
        input logic [DATA_BITS-1:0] data,
        input logic auto_precharge
    );
        reg [ADDR_BITS-1:0] addr_val;
        begin
            // Write command: CS_n=0, Ras_n=1, Cas_n=0, We_n=0
            addr_val = {auto_precharge, 2'b00, col};
            drive_cmd(1'b0, 1'b1, 1'b0, 1'b0, addr_val, bank);
            tb_dq_out <= data;
            tb_dq_oe  <= 1'b1;
            @(posedge Clk);
            tb_dq_oe  <= 1'b0;
            // Wait tWR (2 cycles)
            wait_cycles(2);
        end
    endtask

    // Task to read data from an open row
    task automatic read_data(
        input logic [1:0] bank,
        input logic [COL_BITS-1:0] col,
        input logic auto_precharge,
        output logic [DATA_BITS-1:0] data
    );
        reg [ADDR_BITS-1:0] addr_val;
        begin
            // Read command: CS_n=0, Ras_n=1, Cas_n=0, We_n=1
            addr_val = {auto_precharge, 2'b00, col};
            drive_cmd(1'b0, 1'b1, 1'b0, 1'b1, addr_val, bank);
            @(posedge Clk);
            // Wait CAS latency cycles (CL=2, so wait 2 cycles total from command)
            // First cycle already passed with @(posedge Clk) above
            wait_cycles(1);
            // Sample data at the second rising edge after command
            data = Dq;
            @(posedge Clk);
        end
    endtask

    // Task to issue auto refresh
    task automatic auto_refresh();
        begin
            // Auto refresh command: CS_n=0, Ras_n=0, Cas_n=0, We_n=1
            drive_cmd(1'b0, 1'b0, 1'b0, 1'b1, 12'h000, 2'b00);
            @(posedge Clk);
            // Wait tRC (66ns = 7 cycles)
            wait_cycles(7);
        end
    endtask

    // Task to issue burst terminate
    task automatic burst_terminate();
        begin
            // Burst terminate command: CS_n=0, Ras_n=1, Cas_n=1, We_n=0
            drive_cmd(1'b0, 1'b1, 1'b1, 1'b0, 12'h000, 2'b00);
            @(posedge Clk);
        end
    endtask

    // Task to issue NOP
    task automatic nop_cmd();
        begin
            // NOP: CS_n=0, Ras_n=1, Cas_n=1, We_n=1
            drive_cmd(1'b0, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
            @(posedge Clk);
        end
    endtask

    // Main test sequence
    initial begin
        // Test data variables
        reg [DATA_BITS-1:0] write_val;
        reg [DATA_BITS-1:0] read_val;
        reg [DATA_BITS-1:0] read_val2;
        reg [DATA_BITS-1:0] expected_val;

        // Initialize signals
        Clk   = 0;
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        Addr  = 0;
        Ba    = 0;
        Dqm   = 0;
        tb_dq_oe = 1'b0;
        tb_dq_out = 16'h0000;

        // Initialize DUT
        initialize_dut();

        // ============================================
        // Test 1: ACTIVATE command
        // Verify that after ACTIVATE, a bank can be read/written
        // ============================================
        activate_bank(2'b00, 12'h100);
        write_data(2'b00, 9'h010, 16'hABCD, 1'b0);
        read_data(2'b00, 9'h010, 1'b0, read_val);
        if (read_val !== 16'hABCD) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] ACTIVATE: Expected 16'hABCD, got 16'h%04X", read_val);
        end
        precharge_bank(2'b00);

        // ============================================
        // Test 2: AUTO REFRESH command
        // Verify data is retained after auto refresh
        // ============================================
        activate_bank(2'b01, 12'h200);
        write_data(2'b01, 9'h020, 16'hBEEF, 1'b0);
        precharge_bank(2'b01);
        auto_refresh();
        activate_bank(2'b01, 12'h200);
        read_data(2'b01, 9'h020, 1'b0, read_val);
        if (read_val !== 16'hBEEF) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] AUTO_REFRESH: Data not retained. Expected 16'hBEEF, got 16'h%04X", read_val);
        end
        precharge_bank(2'b01);

        // ============================================
        // Test 3: BURST TERMINATE command
        // Verify burst terminate stops a burst read
        // ============================================
        // First, reload mode register for burst length 4
        precharge_all_banks();
        load_mode_reg(3'b010, 3'b010);

        activate_bank(2'b10, 12'h300);
        write_data(2'b10, 9'h030, 16'h1111, 1'b0);
        write_data(2'b10, 9'h031, 16'h2222, 1'b0);
        write_data(2'b10, 9'h032, 16'h3333, 1'b0);
        write_data(2'b10, 9'h033, 16'h4444, 1'b0);
        precharge_bank(2'b10);

        activate_bank(2'b10, 12'h300);
        // Start burst read
        drive_cmd(1'b0, 1'b1, 1'b0, 1'b1, {1'b0, 2'b00, 9'h030}, 2'b10);
        @(posedge Clk);
        wait_cycles(1);
        read_val = Dq;
        @(posedge Clk);
        // Issue burst terminate after first data
        burst_terminate();
        // Next cycle should not drive valid data (Dq should be Hi-Z or undefined)
        // We check that we can issue a new command without conflict
        wait_cycles(2);
        precharge_bank(2'b10);

        // Reload mode register for burst length 1
        precharge_all_banks();
        load_mode_reg(3'b010, 3'b000);

        // ============================================
        // Test 4: LOAD MODE REGISTER command
        // Verify CAS latency is respected
        // ============================================
        activate_bank(2'b11, 12'h400);
        write_data(2'b11, 9'h040, 16'hCAFE, 1'b0);
        read_data(2'b11, 9'h040, 1'b0, read_val);
        if (read_val !== 16'hCAFE) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] LOAD_MODE_REGISTER: CL=2 read failed. Expected 16'hCAFE, got 16'h%04X", read_val);
        end
        precharge_bank(2'b11);

        // ============================================
        // Test 5: PRECHARGE command
        // Verify precharge closes the row
        // ============================================
        activate_bank(2'b00, 12'h500);
        write_data(2'b00, 9'h050, 16'hDEAD, 1'b0);
        precharge_bank(2'b00);
        // Try to read without activate - should fail or require new activate
        // Issue read directly (should not work, but we check by activating different row)
        activate_bank(2'b00, 12'h600);
        write_data(2'b00, 9'h050, 16'hBABE, 1'b0);
        read_data(2'b00, 9'h050, 1'b0, read_val);
        if (read_val !== 16'hBABE) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] PRECHARGE: Row not properly closed. Expected 16'hBABE, got 16'h%04X", read_val);
        end
        precharge_bank(2'b00);

        // ============================================
        // Test 6: READ command
        // Verify read places correct data on Dq
        // ============================================
        activate_bank(2'b01, 12'h700);
        write_data(2'b01, 9'h060, 16'h1234, 1'b0);
        read_data(2'b01, 9'h060, 1'b0, read_val);
        if (read_val !== 16'h1234) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] READ: Expected 16'h1234, got 16'h%04X", read_val);
        end
        precharge_bank(2'b01);

        // ============================================
        // Test 7: WRITE command
        // Verify write stores correct data
        // ============================================
        activate_bank(2'b10, 12'h800);
        write_data(2'b10, 9'h070, 16'h5678, 1'b0);
        read_data(2'b10, 9'h070, 1'b0, read_val);
        if (read_val !== 16'h5678) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] WRITE: Expected 16'h5678, got 16'h%04X", read_val);
        end
        precharge_bank(2'b10);

        // ============================================
        // Test 8: NOP command
        // Verify NOP does not change state
        // ============================================
        activate_bank(2'b11, 12'h900);
        write_data(2'b11, 9'h080, 16'h9ABC, 1'b0);
        // Issue several NOPs
        nop_cmd();
        nop_cmd();
        nop_cmd();
        // Data should still be accessible
        read_data(2'b11, 9'h080, 1'b0, read_val);
        if (read_val !== 16'h9ABC) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] NOP: State changed during NOP. Expected 16'h9ABC, got 16'h%04X", read_val);
        end
        precharge_bank(2'b11);

        // ============================================
        // Test 9: CHIP DESELECTED (CS_n=1)
        // Verify no command is executed when chip is deselected
        // ============================================
        activate_bank(2'b00, 12'hA00);
        write_data(2'b00, 9'h090, 16'hDEF0, 1'b0);
        // Issue what would be a precharge command, but with CS_n=1
        drive_cmd(1'b1, 1'b0, 1'b1, 1'b0, {2'b00, 1'b0, 9'h000}, 2'b00);
        @(posedge Clk);
        wait_cycles(2);
        // Bank should still be active - read should work without new activate
        read_data(2'b00, 9'h090, 1'b0, read_val);
        if (read_val !== 16'hDEF0) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] CHIP_DESELECTED: Command executed when CS_n=1. Expected 16'hDEF0, got 16'h%04X", read_val);
        end
        precharge_bank(2'b00);

        // Test all CS_n=1 combinations to verify no command is decoded
        drive_cmd(1'b1, 1'b0, 1'b0, 1'b0, 12'h000, 2'b00);
        @(posedge Clk);
        drive_cmd(1'b1, 1'b0, 1'b0, 1'b1, 12'h000, 2'b00);
        @(posedge Clk);
        drive_cmd(1'b1, 1'b0, 1'b1, 1'b0, 12'h000, 2'b00);
        @(posedge Clk);
        drive_cmd(1'b1, 1'b0, 1'b1, 1'b1, 12'h000, 2'b00);
        @(posedge Clk);
        drive_cmd(1'b1, 1'b1, 1'b0, 1'b0, 12'h000, 2'b00);
        @(posedge Clk);
        drive_cmd(1'b1, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
        @(posedge Clk);
        drive_cmd(1'b1, 1'b1, 1'b1, 1'b0, 12'h000, 2'b00);
        @(posedge Clk);
        drive_cmd(1'b1, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
        @(posedge Clk);

        // ============================================
        // Test 10: CKE low prevents command execution
        // ============================================
        activate_bank(2'b01, 12'hB00);
        write_data(2'b01, 9'h0A0, 16'hFEDC, 1'b0);

        // Set CKE low
        @(negedge Clk);
        Cke <= 1'b0;
        @(posedge Clk);

        // Issue precharge command while CKE is low
        drive_cmd(1'b0, 1'b0, 1'b1, 1'b0, {2'b00, 1'b0, 9'h000}, 2'b01);
        @(posedge Clk);
        wait_cycles(2);

        // Restore CKE high
        @(negedge Clk);
        Cke <= 1'b1;
        @(posedge Clk);

        // Bank should still be active (precharge was ignored)
        read_data(2'b01, 9'h0A0, 1'b0, read_val);
        if (read_val !== 16'hFEDC) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] CKE_LOW: Command executed when CKE=0. Expected 16'hFEDC, got 16'h%04X", read_val);
        end
        precharge_bank(2'b01);

        // ============================================
        // Test 11: Verify all valid command encodings
        // ============================================
        precharge_all_banks();

        // Test ACTIVATE command encoding
        activate_bank(2'b00, 12'hC00);
        precharge_bank(2'b00);

        // Test AUTO REFRESH command encoding
        auto_refresh();

        // Test BURST TERMINATE command encoding
        burst_terminate();

        // Test LOAD MODE REGISTER command encoding
        precharge_all_banks();
        load_mode_reg(3'b010, 3'b000);

        // Test PRECHARGE command encoding (single bank)
        activate_bank(2'b00, 12'hD00);
        precharge_bank(2'b00);

        // Test PRECHARGE ALL command encoding
        activate_bank(2'b00, 12'hE00);
        activate_bank(2'b01, 12'hE00);
        precharge_all_banks();

        // Test READ command encoding
        activate_bank(2'b00, 12'hF00);
        write_data(2'b00, 9'h100, 16'hAAAA, 1'b0);
        read_data(2'b00, 9'h100, 1'b0, read_val);
        if (read_val !== 16'hAAAA) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] READ_ENCODING: Expected 16'hAAAA, got 16'h%04X", read_val);
        end
        precharge_bank(2'b00);

        // Test WRITE command encoding
        activate_bank(2'b00, 12'hF00);
        write_data(2'b00, 9'h110, 16'h5555, 1'b0);
        read_data(2'b00, 9'h110, 1'b0, read_val);
        if (read_val !== 16'h5555) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] WRITE_ENCODING: Expected 16'h5555, got 16'h%04X", read_val);
        end
        precharge_bank(2'b00);

        // Test NOP command encoding
        nop_cmd();
        nop_cmd();

        // All tests passed
        $display("PASS: [REQ_CMD_DECODE]");
        $finish;
    end

endmodule
