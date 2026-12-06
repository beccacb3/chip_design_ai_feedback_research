`timescale 1ns / 1ps

module tb_REQ_BURST_TERMINATE;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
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
        .Cas_n(Cas_n),
        .Ras_n(Ras_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Testbench control
    reg [DATA_BITS-1:0] drive_data;
    reg                 drive_enable;
    assign Dq = drive_enable ? drive_data : {DATA_BITS{1'bz}};

    // Clock generation
    initial begin
        Clk = 1'b0;
        forever #5 Clk = ~Clk;
    end

    // Command encoding
    localparam CMD_ACTIVE           = 4'b0011;
    localparam CMD_READ             = 4'b0101;
    localparam CMD_WRITE            = 4'b0100;
    localparam CMD_BURST_TERMINATE  = 4'b0110;
    localparam CMD_PRECHARGE        = 4'b0010;
    localparam CMD_LOAD_MODE_REG    = 4'b0000;
    localparam CMD_NOP              = 4'b0111;
    localparam CMD_AUTO_REFRESH     = 4'b0001;

    // Mode register values
    localparam MODE_REG_CAS2_BURST4 = 12'b0010_0_010; // CAS=2, Burst=4
    localparam MODE_REG_CAS3_BURST4 = 12'b0011_0_010; // CAS=3, Burst=4

    // Timing parameters in nanoseconds
    localparam real T_RP_NS  = 20.0;
    localparam real T_RCD_NS = 20.0;
    localparam real T_RC_NS  = 66.0;
    localparam real T_MRD_NS = 20.0;
    localparam real T_WR_NS  = 15.0;

    // Helper task: send command
    task send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr;
            Ba   = bank;
            Dqm  = dqm;
        end
    endtask

    // Helper task: wait nanoseconds
    task wait_ns(input real ns);
        real start_time;
        begin
            start_time = $realtime;
            while (($realtime - start_time) < ns) begin
                @(posedge Clk);
                #1;
            end
        end
    endtask

    // Helper task: wait cycles
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
                #1;
            end
        end
    endtask

    // Helper task: initialize DUT
    task init_dut();
        begin
            Cke  = 1'b1;
            drive_enable = 1'b0;
            send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);
            wait_ns(200000.0); // 200us power-up delay

            // Precharge all banks (A10=1 for all banks)
            send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
            wait_ns(T_RP_NS + 10.0); // tRP with margin

            // Auto refresh cycles (need tRC between them)
            send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_ns(T_RC_NS + 10.0); // tRC after first refresh

            send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_ns(T_RC_NS + 10.0); // tRC after second refresh

            // Precharge all banks again before Load Mode Register
            send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
            wait_ns(T_RP_NS + 10.0); // tRP

            // Load mode register: CAS=2, Burst=4
            send_cmd(CMD_LOAD_MODE_REG, MODE_REG_CAS2_BURST4, 2'b00, 2'b00);
            wait_ns(T_MRD_NS + 10.0); // tMRD
        end
    endtask

    // Helper task: activate bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        begin
            send_cmd(CMD_ACTIVE, row, bank, 2'b00);
            wait_ns(T_RCD_NS + 10.0); // tRCD
        end
    endtask

    // Helper task: write data (single write, no burst)
    task write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input auto_precharge);
        begin
            send_cmd(CMD_WRITE, {auto_precharge, 2'b00, col}, bank, 2'b00);
            @(posedge Clk);
            #1;
            drive_enable = 1'b1;
            drive_data   = data;
            @(posedge Clk);
            #1;
            drive_enable = 1'b0;
            send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);
            wait_ns(T_WR_NS + 10.0); // tWR
        end
    endtask

    // Helper task: read data and check (single read, no burst)
    task read_and_check(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] expected_data, input auto_precharge);
        reg [DATA_BITS-1:0] captured;
        begin
            send_cmd(CMD_READ, {auto_precharge, 2'b00, col}, bank, 2'b00);
            // CAS latency = 2, data appears after 2 cycles
            wait_cycles(2);
            #1;
            captured = Dq;
            if (captured !== expected_data) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Read data mismatch. Expected: %h, Got: %h", expected_data, captured);
            end
            // Consume remaining burst if not terminated
            wait_cycles(1);
            send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);
        end
    endtask

    // Helper task: precharge all banks
    task precharge_all();
        begin
            send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
            wait_ns(T_RP_NS + 10.0);
        end
    endtask

    // Helper task: load mode register
    task load_mode_reg(input [ADDR_BITS-1:0] mode_val);
        begin
            precharge_all();
            send_cmd(CMD_LOAD_MODE_REG, mode_val, 2'b00, 2'b00);
            wait_ns(T_MRD_NS + 10.0);
        end
    endtask

    // Main test sequence
    initial begin
        reg [DATA_BITS-1:0] test_data;
        reg [DATA_BITS-1:0] captured_data;
        integer i;

        // Initialize
        init_dut();

        // =============================================
        // Test 1: Burst terminate during read burst (CAS=2, Burst=4)
        // =============================================
        $display("Test 1: Burst terminate during read burst");
        activate_bank(2'b00, 12'h100);
        test_data = 16'hABCD;
        write_data(2'b00, 9'h010, test_data, 1'b0); // Write without auto-precharge

        // Start read burst
        send_cmd(CMD_READ, {1'b0, 2'b00, 9'h010}, 2'b00, 2'b00);
        wait_cycles(2); // CAS latency
        #1;
        captured_data = Dq;
        if (captured_data !== test_data) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Test1: First read data mismatch. Expected: %h, Got: %h", test_data, captured_data);
        end

        // Issue burst terminate immediately after first data
        @(posedge Clk);
        #1;
        send_cmd(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);

        // After burst terminate, DQ should be high-Z (no more data driven)
        wait_cycles(1);
        #1;
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Test1: DQ not high-Z after burst terminate. Got: %h", Dq);
        end

        // Verify we can issue a new command after termination
        precharge_all();

        // =============================================
        // Test 2: Burst terminate during write burst
        // =============================================
        $display("Test 2: Burst terminate during write burst");
        activate_bank(2'b01, 12'h200);
        test_data = 16'h1234;
        write_data(2'b01, 9'h020, test_data, 1'b0);

        // Start write burst
        send_cmd(CMD_WRITE, {1'b0, 2'b00, 9'h020}, 2'b01, 2'b00);
        @(posedge Clk);
        #1;
        drive_enable = 1'b1;
        drive_data   = 16'h5678;
        @(posedge Clk);
        #1;
        // Issue burst terminate after first write data
        send_cmd(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        drive_enable = 1'b0;
        @(posedge Clk);
        #1;
        send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);

        // Verify that only the first data was written (second should be masked by terminate)
        // Read back to check
        wait_ns(T_WR_NS + 10.0); // tWR + margin
        precharge_all();
        activate_bank(2'b01, 12'h200);
        read_and_check(2'b01, 9'h020, 16'h5678, 1'b0); // First data should be written

        // =============================================
        // Test 3: Burst terminate with CAS=3
        // =============================================
        $display("Test 3: Burst terminate with CAS=3");
        // Reload mode register for CAS=3
        load_mode_reg(MODE_REG_CAS3_BURST4);

        activate_bank(2'b10, 12'h300);
        test_data = 16'hDEAD;
        write_data(2'b10, 9'h030, test_data, 1'b0);

        // Start read burst with CAS=3
        send_cmd(CMD_READ, {1'b0, 2'b00, 9'h030}, 2'b10, 2'b00);
        wait_cycles(3); // CAS latency = 3
        #1;
        captured_data = Dq;
        if (captured_data !== test_data) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Test3: First read data mismatch. Expected: %h, Got: %h", test_data, captured_data);
        end

        // Issue burst terminate
        @(posedge Clk);
        #1;
        send_cmd(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);

        // DQ should be high-Z
        wait_cycles(1);
        #1;
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Test3: DQ not high-Z after burst terminate with CAS=3. Got: %h", Dq);
        end

        // =============================================
        // Test 4: Burst terminate during auto-precharge read
        // =============================================
        $display("Test 4: Burst terminate during auto-precharge read");
        // Reload CAS=2
        load_mode_reg(MODE_REG_CAS2_BURST4);

        activate_bank(2'b11, 12'h400);
        test_data = 16'hBEEF;
        write_data(2'b11, 9'h040, test_data, 1'b0);

        // Start read with auto-precharge
        send_cmd(CMD_READ, {1'b1, 2'b00, 9'h040}, 2'b11, 2'b00);
        wait_cycles(2);
        #1;
        captured_data = Dq;
        if (captured_data !== test_data) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Test4: First read data mismatch. Expected: %h, Got: %h", test_data, captured_data);
        end

        // Issue burst terminate
        @(posedge Clk);
        #1;
        send_cmd(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);

        // DQ should be high-Z
        wait_cycles(1);
        #1;
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Test4: DQ not high-Z after burst terminate with auto-precharge. Got: %h", Dq);
        end

        // =============================================
        // Test 5: Burst terminate before any data output
        // =============================================
        $display("Test 5: Burst terminate before any data output");
        activate_bank(2'b00, 12'h500);
        test_data = 16'hCAFE;
        write_data(2'b00, 9'h050, test_data, 1'b0);

        // Start read burst
        send_cmd(CMD_READ, {1'b0, 2'b00, 9'h050}, 2'b00, 2'b00);
        // Issue burst terminate immediately (next cycle)
        @(posedge Clk);
        #1;
        send_cmd(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);

        // Wait for CAS latency, DQ should remain high-Z
        wait_cycles(1);
        #1;
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Test5: DQ not high-Z when burst terminated before CAS latency. Got: %h", Dq);
        end

        // =============================================
        // Test 6: Multiple burst terminates
        // =============================================
        $display("Test 6: Multiple burst terminates");
        activate_bank(2'b01, 12'h600);
        test_data = 16'hF00D;
        write_data(2'b01, 9'h060, test_data, 1'b0);

        send_cmd(CMD_READ, {1'b0, 2'b00, 9'h060}, 2'b01, 2'b00);
        wait_cycles(2);
        #1;
        captured_data = Dq;
        if (captured_data !== test_data) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Test6: First read data mismatch. Expected: %h, Got: %h", test_data, captured_data);
        end

        // Issue first burst terminate
        @(posedge Clk);
        #1;
        send_cmd(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        // Issue second burst terminate (should be harmless)
        send_cmd(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);

        wait_cycles(1);
        #1;
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Test6: DQ not high-Z after multiple burst terminates. Got: %h", Dq);
        end

        // All tests passed
        $display("PASS: [REQ_BURST_TERMINATE]");
        $finish;
    end

endmodule
