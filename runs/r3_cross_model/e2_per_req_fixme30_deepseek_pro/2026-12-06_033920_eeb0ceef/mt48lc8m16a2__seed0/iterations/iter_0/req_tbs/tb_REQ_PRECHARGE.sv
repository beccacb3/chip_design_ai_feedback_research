module tb_REQ_PRECHARGE;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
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
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    typedef enum logic [3:0] {
        CMD_NOP          = 4'b0111,
        CMD_ACTIVATE     = 4'b0011,
        CMD_READ         = 4'b0101,
        CMD_WRITE        = 4'b0100,
        CMD_PRECHARGE    = 4'b0010,
        CMD_AUTO_REFRESH = 4'b0001,
        CMD_LOAD_MODE    = 4'b0000
    } cmd_t;

    // Task: send command
    task automatic send_cmd(input cmd_t cmd, input [ADDR_BITS-1:0] a, input [1:0] b, input [1:0] dqm_val = 2'b00);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = a;
        Ba   = b;
        Dqm  = dqm_val;
    endtask

    // Task: wait cycles with CKE high
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task: initialize DUT
    task automatic init_dut();
        // Power-up sequence: NOPs, then precharge all, then two auto-refresh, then load mode
        Cke  = 1'b1;
        Cs_n = 1'b1;
        Ras_n= 1'b1;
        Cas_n= 1'b1;
        We_n = 1'b1;
        Addr = 12'h000;
        Ba   = 2'b00;
        Dqm  = 2'b00;

        wait_cycles(200); // 200 us simulation delay

        // Precharge all banks
        @(posedge Clk);
        send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00);
        wait_cycles(2); // tRP

        // Two auto-refresh
        @(posedge Clk);
        send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00);
        wait_cycles(8); // tRC

        @(posedge Clk);
        send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00);
        wait_cycles(8);

        // Load mode register: CAS latency 2, burst length 1
        @(posedge Clk);
        send_cmd(CMD_LOAD_MODE, 12'h020, 2'b00);
        wait_cycles(2); // tMRD
    endtask

    // Task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        @(posedge Clk);
        send_cmd(CMD_ACTIVATE, row, bank);
        wait_cycles(2); // tRCD
    endtask

    // Task: precharge command
    task automatic precharge_cmd(input logic a10, input [1:0] bank);
        @(posedge Clk);
        send_cmd(CMD_PRECHARGE, {a10, 11'h000}, bank);
        wait_cycles(2); // tRP
    endtask

    // Task: write data to a bank (burst length 1)
    task automatic write_bank(input [1:0] bank, input [ADDR_BITS-1:0] col, input [DATA_BITS-1:0] data);
        @(posedge Clk);
        send_cmd(CMD_WRITE, col, bank);
        @(posedge Clk); // wait one cycle for data
        // Drive data on Dq
        force Dq = data;
        @(posedge Clk);
        release Dq;
        wait_cycles(2); // tWR
    endtask

    // Task: read data from a bank (burst length 1)
    task automatic read_bank(input [1:0] bank, input [ADDR_BITS-1:0] col, output [DATA_BITS-1:0] data);
        @(posedge Clk);
        send_cmd(CMD_READ, col, bank);
        wait_cycles(2); // CAS latency 2
        data = Dq;
        @(posedge Clk);
    endtask

    // Check if a bank is precharged by attempting to activate it and then writing/reading
    // If precharged, activation should succeed and data should be retained.
    // We'll use a more direct method: after precharge, activate the same bank with a different row,
    // write data, then read back to ensure the bank was properly precharged and can be reactivated.
    // Also, we can check that data from the previous row is not accessible (since precharge closes the row).

    // Test scenarios
    initial begin
        // Initialize
        Clk = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 0;

        init_dut();

        // Scenario: precharge_all_banks (all banks precharged initially, precharge all again)
        $display("Test: precharge_all_banks");
        precharge_cmd(1'b1, 2'b00); // A10=1, all banks
        // After precharge all, all banks should be precharged.
        // Verify by activating each bank and writing/reading.
        for (int b = 0; b < 4; b++) begin
            activate_bank(b[1:0], 12'h100 + b);
            write_bank(b[1:0], 12'h010, 16'hA000 + b);
            automatic logic [DATA_BITS-1:0] rd;
            read_bank(b[1:0], 12'h010, rd);
            if (rd !== (16'hA000 + b)) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_banks: Bank %0d data mismatch after precharge all. Expected %h, got %h", b, 16'hA000 + b, rd);
            // Precharge this bank for next test
            precharge_cmd(1'b0, b[1:0]);
        end

        // Scenario: precharge_bank0
        $display("Test: precharge_bank0");
        activate_bank(2'd0, 12'h200);
        write_bank(2'd0, 12'h020, 16'hBEEF);
        precharge_cmd(1'b0, 2'd0); // precharge bank0
        // Verify bank0 is precharged by activating a different row and writing
        activate_bank(2'd0, 12'h300);
        write_bank(2'd0, 12'h030, 16'hCAFE);
        automatic logic [DATA_BITS-1:0] rd0;
        read_bank(2'd0, 12'h030, rd0);
        if (rd0 !== 16'hCAFE) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank0: Data mismatch after reactivation. Expected %h, got %h", 16'hCAFE, rd0);
        // Also verify old row data is not accessible (should be lost or not active)
        // Attempt to read from old row without activation should not be possible, but we can activate old row and check it's empty (X or 0)
        precharge_cmd(1'b0, 2'd0);
        activate_bank(2'd0, 12'h200);
        read_bank(2'd0, 12'h020, rd0);
        // After precharge and reactivation of same row, data should be lost (SDRAM requires refresh to retain, but we didn't refresh, so it's unknown)
        // We just check that the bank was precharged and can be reactivated.
        precharge_cmd(1'b0, 2'd0);

        // Scenario: precharge_bank1
        $display("Test: precharge_bank1");
        activate_bank(2'd1, 12'h400);
        write_bank(2'd1, 12'h040, 16'h1111);
        precharge_cmd(1'b0, 2'd1);
        activate_bank(2'd1, 12'h500);
        write_bank(2'd1, 12'h050, 16'h2222);
        automatic logic [DATA_BITS-1:0] rd1;
        read_bank(2'd1, 12'h050, rd1);
        if (rd1 !== 16'h2222) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank1: Data mismatch. Expected %h, got %h", 16'h2222, rd1);
        precharge_cmd(1'b0, 2'd1);

        // Scenario: precharge_bank2
        $display("Test: precharge_bank2");
        activate_bank(2'd2, 12'h600);
        write_bank(2'd2, 12'h060, 16'h3333);
        precharge_cmd(1'b0, 2'd2);
        activate_bank(2'd2, 12'h700);
        write_bank(2'd2, 12'h070, 16'h4444);
        automatic logic [DATA_BITS-1:0] rd2;
        read_bank(2'd2, 12'h070, rd2);
        if (rd2 !== 16'h4444) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank2: Data mismatch. Expected %h, got %h", 16'h4444, rd2);
        precharge_cmd(1'b0, 2'd2);

        // Scenario: precharge_bank3
        $display("Test: precharge_bank3");
        activate_bank(2'd3, 12'h800);
        write_bank(2'd3, 12'h080, 16'h5555);
        precharge_cmd(1'b0, 2'd3);
        activate_bank(2'd3, 12'h900);
        write_bank(2'd3, 12'h090, 16'h6666);
        automatic logic [DATA_BITS-1:0] rd3;
        read_bank(2'd3, 12'h090, rd3);
        if (rd3 !== 16'h6666) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank3: Data mismatch. Expected %h, got %h", 16'h6666, rd3);
        precharge_cmd(1'b0, 2'd3);

        // Scenario: precharge_active_bank0
        $display("Test: precharge_active_bank0");
        activate_bank(2'd0, 12'hA00);
        write_bank(2'd0, 12'h0A0, 16'h7777);
        // Bank0 is active, now precharge it
        precharge_cmd(1'b0, 2'd0);
        // Verify it's precharged by activating a new row
        activate_bank(2'd0, 12'hB00);
        write_bank(2'd0, 12'h0B0, 16'h8888);
        read_bank(2'd0, 12'h0B0, rd0);
        if (rd0 !== 16'h8888) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank0: Data mismatch. Expected %h, got %h", 16'h8888, rd0);
        precharge_cmd(1'b0, 2'd0);

        // Scenario: precharge_active_bank1
        $display("Test: precharge_active_bank1");
        activate_bank(2'd1, 12'hC00);
        write_bank(2'd1, 12'h0C0, 16'h9999);
        precharge_cmd(1'b0, 2'd1);
        activate_bank(2'd1, 12'hD00);
        write_bank(2'd1, 12'h0D0, 16'hAAAA);
        read_bank(2'd1, 12'h0D0, rd1);
        if (rd1 !== 16'hAAAA) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank1: Data mismatch. Expected %h, got %h", 16'hAAAA, rd1);
        precharge_cmd(1'b0, 2'd1);

        // Scenario: precharge_active_bank2
        $display("Test: precharge_active_bank2");
        activate_bank(2'd2, 12'hE00);
        write_bank(2'd2, 12'h0E0, 16'hBBBB);
        precharge_cmd(1'b0, 2'd2);
        activate_bank(2'd2, 12'hF00);
        write_bank(2'd2, 12'h0F0, 16'hCCCC);
        read_bank(2'd2, 12'h0F0, rd2);
        if (rd2 !== 16'hCCCC) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank2: Data mismatch. Expected %h, got %h", 16'hCCCC, rd2);
        precharge_cmd(1'b0, 2'd2);

        // Scenario: precharge_active_bank3
        $display("Test: precharge_active_bank3");
        activate_bank(2'd3, 12'h100);
        write_bank(2'd3, 12'h100, 16'hDDDD);
        precharge_cmd(1'b0, 2'd3);
        activate_bank(2'd3, 12'h200);
        write_bank(2'd3, 12'h200, 16'hEEEE);
        read_bank(2'd3, 12'h200, rd3);
        if (rd3 !== 16'hEEEE) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank3: Data mismatch. Expected %h, got %h", 16'hEEEE, rd3);
        precharge_cmd(1'b0, 2'd3);

        // Scenario: precharge_all_with_active_bank
        $display("Test: precharge_all_with_active_bank");
        // Activate multiple banks
        activate_bank(2'd0, 12'h300);
        write_bank(2'd0, 12'h300, 16'h1111);
        activate_bank(2'd1, 12'h400);
        write_bank(2'd1, 12'h400, 16'h2222);
        activate_bank(2'd2, 12'h500);
        write_bank(2'd2, 12'h500, 16'h3333);
        activate_bank(2'd3, 12'h600);
        write_bank(2'd3, 12'h600, 16'h4444);
        // Now precharge all banks (A10=1)
        precharge_cmd(1'b1, 2'b00);
        // Verify all banks are precharged by activating new rows and writing
        for (int b = 0; b < 4; b++) begin
            activate_bank(b[1:0], 12'h700 + b);
            write_bank(b[1:0], 12'h700 + b, 16'hA000 + b);
            automatic logic [DATA_BITS-1:0] rd;
            read_bank(b[1:0], 12'h700 + b, rd);
            if (rd !== (16'hA000 + b)) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_with_active_bank: Bank %0d data mismatch after precharge all. Expected %h, got %h", b, 16'hA000 + b, rd);
            precharge_cmd(1'b0, b[1:0]);
        end

        $display("PASS: [REQ_PRECHARGE]");
        $finish;
    end

endmodule
