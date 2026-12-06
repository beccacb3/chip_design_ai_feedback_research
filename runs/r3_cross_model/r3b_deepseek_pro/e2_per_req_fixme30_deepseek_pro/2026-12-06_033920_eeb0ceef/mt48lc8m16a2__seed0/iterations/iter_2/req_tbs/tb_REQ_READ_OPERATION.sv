`timescale 1ns / 1ps

module tb_REQ_READ_OPERATION;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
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

    // Testbench control
    reg  [DATA_BITS-1:0]  tb_dq_drive;
    reg                   tb_dq_oe;        // 1 = drive Dq, 0 = high-Z
    reg                   check_enable;
    integer               error_count;

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq   (Dq),
        .Addr (Addr),
        .Ba   (Ba),
        .Clk  (Clk),
        .Cke  (Cke),
        .Cs_n (Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n (We_n),
        .Dqm  (Dqm)
    );

    // Bidirectional Dq control
    assign Dq = tb_dq_oe ? tb_dq_drive : {DATA_BITS{1'bz}};

    // Clock generation: 100 MHz (10ns period)
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP             = 4'b0111;
    localparam CMD_ACTIVE          = 4'b0011;
    localparam CMD_READ            = 4'b0101;
    localparam CMD_WRITE           = 4'b0100;
    localparam CMD_PRECHARGE       = 4'b0010;
    localparam CMD_AUTO_REFRESH    = 4'b0001;
    localparam CMD_LOAD_MODE_REG   = 4'b0000;

    // Mode register values
    localparam MODE_CAS2_BL1  = 13'b0_0_00_010_0_000;  // CAS=2, BL=1
    localparam MODE_CAS3_BL1  = 13'b0_0_00_011_0_000;  // CAS=3, BL=1
    localparam MODE_CAS2_BL4  = 13'b0_0_00_010_0_010;  // CAS=2, BL=4
    localparam MODE_CAS3_BL4  = 13'b0_0_00_011_0_010;  // CAS=3, BL=4

    // -----------------------------------------------------------------------
    // Helper tasks
    // -----------------------------------------------------------------------

    // Drive command on the next posedge (sample at posedge)
    task automatic cmd_drive(input [3:0] cmd, input [ADDR_BITS-1:0] a, input [1:0] bank, input [1:0] dqm_val);
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = a;
            Ba   = bank;
            Dqm  = dqm_val;
            Cke  = 1'b1;
            tb_dq_oe = 1'b0;
        end
    endtask

    // NOP for one cycle
    task automatic nop_cycle();
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Cke  = 1'b1;
            tb_dq_oe = 1'b0;
        end
    endtask

    // Wait N clock cycles
    task automatic wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                nop_cycle();
            end
        end
    endtask

    // Precharge all banks
    task automatic precharge_all();
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_PRECHARGE;
            Addr = {ADDR_BITS{1'b0}};
            Addr[10] = 1'b1;  // A10=1 for all banks
            Ba   = 2'b00;
            Dqm  = 2'b00;
            Cke  = 1'b1;
            tb_dq_oe = 1'b0;
            wait_cycles(2); // tRP
        end
    endtask

    // Load mode register
    task automatic load_mode(input [ADDR_BITS-1:0] mode_val);
        begin
            cmd_drive(CMD_LOAD_MODE_REG, mode_val, 2'b00, 2'b00);
            wait_cycles(2); // tMRD
        end
    endtask

    // Activate a row in a bank
    task automatic activate(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            cmd_drive(CMD_ACTIVE, row_addr, bank, 2'b00);
            wait_cycles(2); // tRCD
        end
    endtask

    // Write data to a column (no auto precharge)
    // Data must be driven on Dq coincident with the WRITE command (same cycle)
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input [1:0] dqm_val);
        reg [ADDR_BITS-1:0] addr_val;
        begin
            addr_val = {1'b0, 2'b00, col};  // A10=0 (no auto precharge)
            // Drive WRITE command and data simultaneously on the same negedge
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_WRITE;
            Addr = addr_val;
            Ba   = bank;
            Dqm  = dqm_val;
            Cke  = 1'b1;
            tb_dq_oe = 1'b1;
            tb_dq_drive = data;
            // Hold data for one cycle (BL=1), then release
            @(negedge Clk);
            tb_dq_oe = 1'b0;
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Cke  = 1'b1;
            // Wait tWR (write recovery) before precharge: at least 2 cycles
            wait_cycles(2);
        end
    endtask

    // Read data from a column and check
    task automatic read_and_check(
        input [1:0] bank, input [COL_BITS-1:0] col,
        input [DATA_BITS-1:0] exp_data, input [1:0] dqm_val,
        input integer cas_latency, input bit auto_precharge
    );
        reg [ADDR_BITS-1:0] addr_val;
        integer i;
        reg [DATA_BITS-1:0] sampled_data;
        begin
            addr_val = {1'b0, 2'b00, col};
            if (auto_precharge)
                addr_val[10] = 1'b1;
            else
                addr_val[10] = 1'b0;

            // Issue READ command (driven on negedge, sampled by DUT on next posedge)
            cmd_drive(CMD_READ, addr_val, bank, dqm_val);

            // Wait CAS latency cycles.
            // The DUT registers the READ command on the posedge after cmd_drive.
            // CAS latency counts from that registration cycle.
            // After CAS latency cycles, data appears on Dq after tAC from the last posedge.
            for (i = 0; i < cas_latency; i = i + 1) begin
                nop_cycle();
            end

            // Data should be on Dq bus now. Sample after tAC delay from posedge.
            @(posedge Clk);
            #6.0; // tAC = 6.0 ns (access time from posedge)
            sampled_data = Dq;

            if (check_enable) begin
                if (sampled_data !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch. Bank=%0d, Col=%0h, Expected=0x%04h, Got=0x%04h",
                           bank, col, exp_data, sampled_data);
                end
            end

            // After read, drive NOP
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Cke  = 1'b1;
            tb_dq_oe = 1'b0;
        end
    endtask

    // -----------------------------------------------------------------------
    // Initialization
    // -----------------------------------------------------------------------
    initial begin
        Clk = 1'b0;
        Cke = 1'b1;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        Addr = {ADDR_BITS{1'b0}};
        Ba   = 2'b00;
        Dqm  = 2'b00;
        tb_dq_oe = 1'b0;
        tb_dq_drive = {DATA_BITS{1'b0}};
        check_enable = 1'b0;
        error_count = 0;

        // Power-up initialization sequence
        wait_cycles(200); // 200us simulation startup

        // Precharge all banks
        precharge_all();

        // Two auto-refresh cycles
        cmd_drive(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        wait_cycles(8); // tRC
        cmd_drive(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        wait_cycles(8);

        // Load mode register with CAS=3, BL=1
        load_mode(MODE_CAS3_BL1);

        check_enable = 1'b1;

        // -------------------------------------------------------------------
        // Test scenarios
        // -------------------------------------------------------------------

        // Test: read_bank0
        begin
            $display("Test: read_bank0");
            activate(2'b00, 12'h100);
            write_data(2'b00, 9'h10, 16'hAAAA, 2'b00);
            read_and_check(2'b00, 9'h10, 16'hAAAA, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_bank1
        begin
            $display("Test: read_bank1");
            activate(2'b01, 12'h200);
            write_data(2'b01, 9'h20, 16'hBBBB, 2'b00);
            read_and_check(2'b01, 9'h20, 16'hBBBB, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_bank2
        begin
            $display("Test: read_bank2");
            activate(2'b10, 12'h300);
            write_data(2'b10, 9'h30, 16'hCCCC, 2'b00);
            read_and_check(2'b10, 9'h30, 16'hCCCC, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_bank3
        begin
            $display("Test: read_bank3");
            activate(2'b11, 12'h400);
            write_data(2'b11, 9'h40, 16'hDDDD, 2'b00);
            read_and_check(2'b11, 9'h40, 16'hDDDD, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_command_cas_latency_3
        begin
            $display("Test: read_command_cas_latency_3");
            activate(2'b00, 12'h500);
            write_data(2'b00, 9'h50, 16'h1234, 2'b00);
            read_and_check(2'b00, 9'h50, 16'h1234, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_command_cas_latency_2
        begin
            $display("Test: read_command_cas_latency_2");
            // Reload mode register for CAS=2
            load_mode(MODE_CAS2_BL1);
            activate(2'b00, 12'h600);
            write_data(2'b00, 9'h60, 16'h5678, 2'b00);
            read_and_check(2'b00, 9'h60, 16'h5678, 2'b00, 2, 0);
            precharge_all();
            // Restore CAS=3 for remaining tests
            load_mode(MODE_CAS3_BL1);
        end

        // Test: read_with_auto_precharge
        begin
            $display("Test: read_with_auto_precharge");
            activate(2'b01, 12'h700);
            write_data(2'b01, 9'h70, 16'h9ABC, 2'b00);
            read_and_check(2'b01, 9'h70, 16'h9ABC, 2'b00, 3, 1);
            // Bank should be auto-precharged; verify by re-activating and reading
            activate(2'b01, 12'h700);
            read_and_check(2'b01, 9'h70, 16'h9ABC, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_without_auto_precharge
        begin
            $display("Test: read_without_auto_precharge");
            activate(2'b10, 12'h800);
            write_data(2'b10, 9'h80, 16'hDEAD, 2'b00);
            read_and_check(2'b10, 9'h80, 16'hDEAD, 2'b00, 3, 0);
            // Bank should still be active; read again without re-activation
            read_and_check(2'b10, 9'h80, 16'hDEAD, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_transfer_bank0
        begin
            $display("Test: read_transfer_bank0");
            activate(2'b00, 12'h900);
            write_data(2'b00, 9'h00, 16'h1111, 2'b00);
            write_data(2'b00, 9'h01, 16'h2222, 2'b00);
            read_and_check(2'b00, 9'h00, 16'h1111, 2'b00, 3, 0);
            read_and_check(2'b00, 9'h01, 16'h2222, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_transfer_bank1
        begin
            $display("Test: read_transfer_bank1");
            activate(2'b01, 12'hA00);
            write_data(2'b01, 9'h10, 16'h3333, 2'b00);
            write_data(2'b01, 9'h11, 16'h4444, 2'b00);
            read_and_check(2'b01, 9'h10, 16'h3333, 2'b00, 3, 0);
            read_and_check(2'b01, 9'h11, 16'h4444, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_transfer_bank2
        begin
            $display("Test: read_transfer_bank2");
            activate(2'b10, 12'hB00);
            write_data(2'b10, 9'h20, 16'h5555, 2'b00);
            write_data(2'b10, 9'h21, 16'h6666, 2'b00);
            read_and_check(2'b10, 9'h20, 16'h5555, 2'b00, 3, 0);
            read_and_check(2'b10, 9'h21, 16'h6666, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_transfer_bank3
        begin
            $display("Test: read_transfer_bank3");
            activate(2'b11, 12'hC00);
            write_data(2'b11, 9'h30, 16'h7777, 2'b00);
            write_data(2'b11, 9'h31, 16'h8888, 2'b00);
            read_and_check(2'b11, 9'h30, 16'h7777, 2'b00, 3, 0);
            read_and_check(2'b11, 9'h31, 16'h8888, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: DQM masking during read
        begin
            $display("Test: DQM masking during read");
            activate(2'b00, 12'hD00);
            write_data(2'b00, 9'h00, 16'hFFFF, 2'b00);
            // Read with DQM=2'b00 (no mask) - expect full 16'hFFFF
            read_and_check(2'b00, 9'h00, 16'hFFFF, 2'b00, 3, 0);
            // Read with DQM=2'b11 (mask all bytes) - Dq should be Hi-Z
            // We check that Dq is all Z after tAC
            begin
                reg [ADDR_BITS-1:0] addr_val;
                integer i;
                reg [DATA_BITS-1:0] sampled_data;
                addr_val = {1'b0, 2'b00, 9'h00};
                addr_val[10] = 1'b0;
                cmd_drive(CMD_READ, addr_val, 2'b00, 2'b11);
                for (i = 0; i < 3; i = i + 1) begin
                    nop_cycle();
                end
                @(posedge Clk);
                #6.0;
                sampled_data = Dq;
                // With DQM=2'b11, Dq should be all Z (undriven)
                if (sampled_data !== {DATA_BITS{1'bz}}) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM mask failed. Expected all Z, Got=0x%04h", sampled_data);
                end
                @(negedge Clk);
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Cke  = 1'b1;
                tb_dq_oe = 1'b0;
            end
            // Read with DQM=2'b01 (mask lower byte) - upper byte valid, lower byte Hi-Z
            begin
                reg [ADDR_BITS-1:0] addr_val;
                integer i;
                reg [DATA_BITS-1:0] sampled_data;
                addr_val = {1'b0, 2'b00, 9'h00};
                addr_val[10] = 1'b0;
                cmd_drive(CMD_READ, addr_val, 2'b00, 2'b01);
                for (i = 0; i < 3; i = i + 1) begin
                    nop_cycle();
                end
                @(posedge Clk);
                #6.0;
                sampled_data = Dq;
                // Upper byte should be 0xFF, lower byte should be Z
                if (sampled_data[15:8] !== 8'hFF) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM upper byte mask failed. Expected 0xFF, Got=0x%02h", sampled_data[15:8]);
                end
                if (sampled_data[7:0] !== {8{1'bz}}) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM lower byte mask failed. Expected Z, Got=0x%02h", sampled_data[7:0]);
                end
                @(negedge Clk);
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Cke  = 1'b1;
                tb_dq_oe = 1'b0;
            end
            // Read with DQM=2'b10 (mask upper byte) - lower byte valid, upper byte Hi-Z
            begin
                reg [ADDR_BITS-1:0] addr_val;
                integer i;
                reg [DATA_BITS-1:0] sampled_data;
                addr_val = {1'b0, 2'b00, 9'h00};
                addr_val[10] = 1'b0;
                cmd_drive(CMD_READ, addr_val, 2'b00, 2'b10);
                for (i = 0; i < 3; i = i + 1) begin
                    nop_cycle();
                end
                @(posedge Clk);
                #6.0;
                sampled_data = Dq;
                // Lower byte should be 0xFF, upper byte should be Z
                if (sampled_data[7:0] !== 8'hFF) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM lower byte mask failed. Expected 0xFF, Got=0x%02h", sampled_data[7:0]);
                end
                if (sampled_data[15:8] !== {8{1'bz}}) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM upper byte mask failed. Expected Z, Got=0x%02h", sampled_data[15:8]);
                end
                @(negedge Clk);
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Cke  = 1'b1;
                tb_dq_oe = 1'b0;
            end
            precharge_all();
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

    // -----------------------------------------------------------------------
    // Timeout watchdog
    // -----------------------------------------------------------------------
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Simulation timeout");
    end

endmodule
