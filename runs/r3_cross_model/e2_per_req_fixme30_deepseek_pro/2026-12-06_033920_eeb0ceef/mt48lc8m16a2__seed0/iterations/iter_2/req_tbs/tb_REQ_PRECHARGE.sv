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

    // Tri-state driver for Dq
    reg                   drive_dq;
    reg  [DATA_BITS-1:0]  dq_out;
    assign Dq = drive_dq ? dq_out : {DATA_BITS{1'bz}};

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

    // Task: send command on posedge Clk
    task automatic send_cmd(input cmd_t cmd, input [ADDR_BITS-1:0] a, input [1:0] b, input [1:0] dqm_val = 2'b00);
        @(posedge Clk);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = a;
        Ba   = b;
        Dqm  = dqm_val;
    endtask

    // Task: send NOP for specified number of cycles
    task automatic nop_cycles(input int n);
        int i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Addr = 12'h000;
            Ba   = 2'b00;
            Dqm  = 2'b00;
        end
    endtask

    // Task: initialize DUT with proper timing
    task automatic init_dut;
        // Power-up: hold NOP for 200us (200000ns = 20000 cycles at 10ns period)
        Cke  = 1'b1;
        Cs_n = 1'b1;
        Ras_n= 1'b1;
        Cas_n= 1'b1;
        We_n = 1'b1;
        Addr = 12'h000;
        Ba   = 2'b00;
        Dqm  = 2'b00;
        drive_dq = 1'b0;
        dq_out   = 16'h0000;

        // 200us delay (20000 cycles at 10ns)
        nop_cycles(20000);

        // Precharge all banks (A10=1)
        send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00);
        // tRP = 20ns minimum, wait 3 cycles for margin
        nop_cycles(3);

        // First auto-refresh
        send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00);
        // tRC = 66ns minimum, wait 8 cycles for margin
        nop_cycles(8);

        // Second auto-refresh
        send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00);
        nop_cycles(8);

        // Load mode register: CAS latency 2, burst length 1
        // Address: {reserved, WB, opmode, CAS[2:0], BT, burst[2:0]}
        // CAS=2 => 010, burst=1 => 000, sequential, no write burst
        send_cmd(CMD_LOAD_MODE, 12'h020, 2'b00);
        // tMRD = 2 cycles minimum, wait 3 for margin
        nop_cycles(3);
    endtask

    // Task: activate a bank with tRCD delay
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        send_cmd(CMD_ACTIVATE, row, bank);
        // tRCD = 20ns minimum, wait 3 cycles for margin
        nop_cycles(3);
    endtask

    // Task: precharge command with tRP delay
    task automatic precharge_cmd(input logic a10, input [1:0] bank);
        send_cmd(CMD_PRECHARGE, {a10, 11'h000}, bank);
        // tRP = 20ns minimum, wait 3 cycles for margin
        nop_cycles(3);
    endtask

    // Task: write data to a bank (burst length 1)
    task automatic write_bank(input [1:0] bank, input [ADDR_BITS-1:0] col, input [DATA_BITS-1:0] data);
        send_cmd(CMD_WRITE, col, bank);
        // Data is driven on the next cycle after write command
        @(posedge Clk);
        drive_dq = 1'b1;
        dq_out   = data;
        @(posedge Clk);
        drive_dq = 1'b0;
        // tWR = 2 cycles minimum, wait 3 for margin
        nop_cycles(3);
    endtask

    // Task: read data from a bank (burst length 1, CAS latency 2)
    task automatic read_bank(input [1:0] bank, input [ADDR_BITS-1:0] col, output [DATA_BITS-1:0] data);
        send_cmd(CMD_READ, col, bank);
        // CAS latency 2: data appears 2 cycles after read command
        nop_cycles(1);
        @(posedge Clk);
        data = Dq;
        // One more cycle to complete the read
        @(posedge Clk);
    endtask

    // Test scenarios
    initial begin
        // Local variables for read data
        logic [DATA_BITS-1:0] rd;
        logic [DATA_BITS-1:0] rd0;
        logic [DATA_BITS-1:0] rd1;
        logic [DATA_BITS-1:0] rd2;
        logic [DATA_BITS-1:0] rd3;
        int b;

        // Initialize signals
        Clk = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 0;
        drive_dq = 0;
        dq_out = 0;

        // Initialize DUT
        init_dut();

        // Scenario: precharge_all_banks
        // All banks are already precharged from init. Issue precharge all again.
        $display("Test: precharge_all_banks");
        precharge_cmd(1'b1, 2'b00);
        // Verify all banks are precharged by activating each and writing/reading
        for (b = 0; b < 4; b++) begin
            activate_bank(b[1:0], 12'h100 + b);
            write_bank(b[1:0], 12'h010, 16'hA000 + b);
            read_bank(b[1:0], 12'h010, rd);
            if (rd !== (16'hA000 + b)) begin
                $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_banks: Bank %0d data mismatch after precharge all. Expected %h, got %h", b, 16'hA000 + b, rd);
            end
            // Precharge this bank for next test
            precharge_cmd(1'b0, b[1:0]);
        end

        // Scenario: precharge_bank0
        $display("Test: precharge_bank0");
        activate_bank(2'd0, 12'h200);
        write_bank(2'd0, 12'h020, 16'hBEEF);
        precharge_cmd(1'b0, 2'd0);
        // Verify bank0 is precharged by activating a different row
        activate_bank(2'd0, 12'h300);
        write_bank(2'd0, 12'h030, 16'hCAFE);
        read_bank(2'd0, 12'h030, rd0);
        if (rd0 !== 16'hCAFE) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank0: Data mismatch after reactivation. Expected %h, got %h", 16'hCAFE, rd0);
        end
        precharge_cmd(1'b0, 2'd0);

        // Scenario: precharge_bank1
        $display("Test: precharge_bank1");
        activate_bank(2'd1, 12'h400);
        write_bank(2'd1, 12'h040, 16'h1111);
        precharge_cmd(1'b0, 2'd1);
        activate_bank(2'd1, 12'h500);
        write_bank(2'd1, 12'h050, 16'h2222);
        read_bank(2'd1, 12'h050, rd1);
        if (rd1 !== 16'h2222) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank1: Data mismatch. Expected %h, got %h", 16'h2222, rd1);
        end
        precharge_cmd(1'b0, 2'd1);

        // Scenario: precharge_bank2
        $display("Test: precharge_bank2");
        activate_bank(2'd2, 12'h600);
        write_bank(2'd2, 12'h060, 16'h3333);
        precharge_cmd(1'b0, 2'd2);
        activate_bank(2'd2, 12'h700);
        write_bank(2'd2, 12'h070, 16'h4444);
        read_bank(2'd2, 12'h070, rd2);
        if (rd2 !== 16'h4444) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank2: Data mismatch. Expected %h, got %h", 16'h4444, rd2);
        end
        precharge_cmd(1'b0, 2'd2);

        // Scenario: precharge_bank3
        $display("Test: precharge_bank3");
        activate_bank(2'd3, 12'h800);
        write_bank(2'd3, 12'h080, 16'h5555);
        precharge_cmd(1'b0, 2'd3);
        activate_bank(2'd3, 12'h900);
        write_bank(2'd3, 12'h090, 16'h6666);
        read_bank(2'd3, 12'h090, rd3);
        if (rd3 !== 16'h6666) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank3: Data mismatch. Expected %h, got %h", 16'h6666, rd3);
        end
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
        if (rd0 !== 16'h8888) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank0: Data mismatch. Expected %h, got %h", 16'h8888, rd0);
        end
        precharge_cmd(1'b0, 2'd0);

        // Scenario: precharge_active_bank1
        $display("Test: precharge_active_bank1");
        activate_bank(2'd1, 12'hC00);
        write_bank(2'd1, 12'h0C0, 16'h9999);
        precharge_cmd(1'b0, 2'd1);
        activate_bank(2'd1, 12'hD00);
        write_bank(2'd1, 12'h0D0, 16'hAAAA);
        read_bank(2'd1, 12'h0D0, rd1);
        if (rd1 !== 16'hAAAA) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank1: Data mismatch. Expected %h, got %h", 16'hAAAA, rd1);
        end
        precharge_cmd(1'b0, 2'd1);

        // Scenario: precharge_active_bank2
        $display("Test: precharge_active_bank2");
        activate_bank(2'd2, 12'hE00);
        write_bank(2'd2, 12'h0E0, 16'hBBBB);
        precharge_cmd(1'b0, 2'd2);
        activate_bank(2'd2, 12'hF00);
        write_bank(2'd2, 12'h0F0, 16'hCCCC);
        read_bank(2'd2, 12'h0F0, rd2);
        if (rd2 !== 16'hCCCC) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank2: Data mismatch. Expected %h, got %h", 16'hCCCC, rd2);
        end
        precharge_cmd(1'b0, 2'd2);

        // Scenario: precharge_active_bank3
        $display("Test: precharge_active_bank3");
        activate_bank(2'd3, 12'h100);
        write_bank(2'd3, 12'h100, 16'hDDDD);
        precharge_cmd(1'b0, 2'd3);
        activate_bank(2'd3, 12'h200);
        write_bank(2'd3, 12'h200, 16'hEEEE);
        read_bank(2'd3, 12'h200, rd3);
        if (rd3 !== 16'hEEEE) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank3: Data mismatch. Expected %h, got %h", 16'hEEEE, rd3);
        end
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
        for (b = 0; b < 4; b++) begin
            activate_bank(b[1:0], 12'h700 + b);
            write_bank(b[1:0], 12'h700 + b, 16'hA000 + b);
            read_bank(b[1:0], 12'h700 + b, rd);
            if (rd !== (16'hA000 + b)) begin
                $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_with_active_bank: Bank %0d data mismatch after precharge all. Expected %h, got %h", b, 16'hA000 + b, rd);
            end
            precharge_cmd(1'b0, b[1:0]);
        end

        $display("PASS: [REQ_PRECHARGE]");
        $finish;
    end

endmodule
