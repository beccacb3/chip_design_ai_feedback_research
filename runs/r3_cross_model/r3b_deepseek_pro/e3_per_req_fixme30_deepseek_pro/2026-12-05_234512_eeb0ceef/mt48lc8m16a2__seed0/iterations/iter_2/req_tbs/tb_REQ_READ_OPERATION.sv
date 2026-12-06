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
    reg [DATA_BITS-1:0] Dq_drive;
    reg                 Dq_drive_en;
    assign Dq = Dq_drive_en ? Dq_drive : {DATA_BITS{1'bz}};

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial Clk = 0;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register values
    localparam MODE_CAS2_BL1   = 13'b0_0_000_0_0_0_0_010; // CAS=2, BL=1
    localparam MODE_CAS3_BL1   = 13'b0_0_000_0_0_0_0_011; // CAS=3, BL=1

    // Timing parameters (in clock cycles at 100MHz, 10ns period)
    // tRP  = 20ns -> 2 cycles
    // tRCD = 20ns -> 2 cycles
    // tWR  = 15ns -> 2 cycles (round up)
    // tMRD = 2 cycles
    // tRC  = 66ns -> 7 cycles
    // tRAS = 44ns -> 5 cycles
    localparam T_RP  = 2;
    localparam T_RCD = 2;
    localparam T_WR  = 2;
    localparam T_MRD = 2;
    localparam T_RC  = 7;
    localparam T_RAS = 5;

    // Expected memory model
    reg [DATA_BITS-1:0] exp_mem [0:3][0:MEM_SIZES-1];

    // Helper tasks
    task automatic send_cmd;
        input [3:0] cmd;
        input [ADDR_BITS-1:0] addr;
        input [1:0] bank;
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr;
            Ba   = bank;
        end
    endtask

    task automatic nop;
        begin
            send_cmd(CMD_NOP, 0, 0);
        end
    endtask

    task automatic activate;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row;
        begin
            send_cmd(CMD_ACTIVE, row, bank);
        end
    endtask

    task automatic precharge;
        input [1:0] bank;
        begin
            // Precharge specific bank (A10=0)
            send_cmd(CMD_PRECHARGE, {1'b0, {(ADDR_BITS-1){1'b0}}}, bank);
        end
    endtask

    task automatic precharge_all;
        begin
            // Precharge all banks (A10=1)
            send_cmd(CMD_PRECHARGE, {1'b1, {(ADDR_BITS-1){1'b0}}}, 0);
        end
    endtask

    task automatic load_mode;
        input [ADDR_BITS-1:0] mode_val;
        begin
            send_cmd(CMD_LOAD_MODE, mode_val, 0);
        end
    endtask

    task automatic write_cmd;
        input [1:0] bank;
        input [ADDR_BITS-1:0] col;
        input [DATA_BITS-1:0] data;
        input [1:0] mask;
        input auto_precharge;
        begin
            // Write command
            send_cmd(CMD_WRITE, {auto_precharge, col[ADDR_BITS-2:0]}, bank);
            Dqm = mask;
            Dq_drive_en = 1;
            Dq_drive = data;
            @(posedge Clk);
            Dq_drive_en = 0;
            Dqm = 0;
            nop();
        end
    endtask

    task automatic read_cmd;
        input [1:0] bank;
        input [ADDR_BITS-1:0] col;
        input auto_precharge;
        begin
            send_cmd(CMD_READ, {auto_precharge, col[ADDR_BITS-2:0]}, bank);
            Dqm = 0;
            Dq_drive_en = 0;
        end
    endtask

    task automatic wait_cycles;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
                nop();
            end
        end
    endtask

    // Initialize DUT with proper timing
    task automatic init_dut;
        begin
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Dqm = 0;
            Dq_drive_en = 0;
            Addr = 0;
            Ba = 0;

            // Power-up sequence: wait 200us (200000ns = 20000 cycles at 10ns)
            // Use 200 cycles for simulation speed
            wait_cycles(200);

            // Precharge all banks - issue command and hold for one cycle
            precharge_all();
            @(posedge Clk);
            nop();
            // Wait tRP after precharge before Auto Refresh
            wait_cycles(T_RP);

            // Auto Refresh 1
            send_cmd(CMD_AUTO_REFRESH, 0, 0);
            @(posedge Clk);
            nop();
            // Wait tRC after Auto Refresh
            wait_cycles(T_RC);

            // Auto Refresh 2
            send_cmd(CMD_AUTO_REFRESH, 0, 0);
            @(posedge Clk);
            nop();
            // Wait tRC after Auto Refresh
            wait_cycles(T_RC);

            // Load mode register (default CAS=3, BL=1)
            load_mode(MODE_CAS3_BL1);
            @(posedge Clk);
            nop();
            // Wait tMRD after Load Mode Register
            wait_cycles(T_MRD);
        end
    endtask

    // Write data to memory and update expected model
    task automatic write_and_check;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row;
        input [ADDR_BITS-1:0] col;
        input [DATA_BITS-1:0] data;
        input [1:0] mask;
        reg [ADDR_BITS-1:0] row_addr;
        reg [COL_BITS-1:0] col_addr;
        reg [ADDR_BITS+COL_BITS-1:0] mem_addr;
        begin
            // Activate
            activate(bank, row);
            @(posedge Clk);
            nop();
            // Wait tRCD
            wait_cycles(T_RCD);

            // Write
            write_cmd(bank, col, data, mask, 0);
            @(posedge Clk);
            nop();
            // Wait tWR before precharge
            wait_cycles(T_WR);

            // Precharge
            precharge(bank);
            @(posedge Clk);
            nop();
            // Wait tRP
            wait_cycles(T_RP);

            // Update expected memory
            row_addr = row;
            col_addr = col[COL_BITS-1:0];
            mem_addr = {row_addr, col_addr};
            exp_mem[bank][mem_addr] = data;
        end
    endtask

    // Read and check data
    task automatic read_and_check;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row;
        input [ADDR_BITS-1:0] col;
        input [DATA_BITS-1:0] expected_data;
        input integer cas_latency;
        input auto_precharge;
        reg [DATA_BITS-1:0] read_data;
        integer i;
        begin
            // Activate
            activate(bank, row);
            @(posedge Clk);
            nop();
            // Wait tRCD
            wait_cycles(T_RCD);

            // Issue read
            read_cmd(bank, col, auto_precharge);
            @(posedge Clk);
            nop();

            // Wait for CAS latency cycles (data appears after CAS latency)
            // The data is driven by the DUT after the CAS latency, with tAC delay
            // from the clock edge. Sample after a small delay from the posedge
            // to ensure data is valid.
            for (i = 0; i < cas_latency; i = i + 1) begin
                @(posedge Clk);
                nop();
            end

            // Sample data after tAC delay from the last posedge
            // tAC = 6.0ns, so sample at 6ns after posedge
            #6.0;
            read_data = Dq;
            // Return to posedge alignment
            #(CLK_PERIOD - 6.0);
            nop();

            // Check
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch. Bank=%0d, Row=%0h, Col=%0h, Expected=%0h, Got=%0h",
                       bank, row, col, expected_data, read_data);
            end

            // If no auto precharge, precharge manually
            if (!auto_precharge) begin
                // Calculate remaining cycles to meet tRAS
                // tRAS is measured from activate to precharge
                // We've already waited: 1 (activate) + T_RCD + 1 (read) + cas_latency + 1 (sample)
                // Total cycles so far: 1 + T_RCD + 1 + cas_latency + 1 = T_RCD + cas_latency + 3
                // Need to wait: T_RAS - (T_RCD + cas_latency + 3)
                // But we also need to account for the #6.0 delay which consumed part of a cycle
                // For simplicity, wait enough cycles to ensure tRAS is met
                // Minimum wait: T_RAS - T_RCD - cas_latency - 2
                // Add extra margin to be safe
                wait_cycles(T_RAS + 1);
                precharge(bank);
                @(posedge Clk);
                nop();
                wait_cycles(T_RP);
            end else begin
                // Wait for auto precharge to complete (tRP)
                wait_cycles(T_RP + 2);
            end
        end
    endtask

    // Test: read_command_cas_latency_3
    task automatic test_read_cas3;
        reg [DATA_BITS-1:0] test_data;
        begin
            $display("Running test_read_cas3...");
            init_dut();

            // Write test data
            test_data = 16'hABCD;
            write_and_check(0, 12'h100, 9'h10, test_data, 2'b00);

            // Read with CAS=3
            read_and_check(0, 12'h100, 9'h10, test_data, 3, 0);
        end
    endtask

    // Test: read_command_cas_latency_2
    task automatic test_read_cas2;
        reg [DATA_BITS-1:0] test_data;
        begin
            $display("Running test_read_cas2...");
            init_dut();

            // Load mode with CAS=2
            load_mode(MODE_CAS2_BL1);
            @(posedge Clk);
            nop();
            wait_cycles(T_MRD);

            // Write test data
            test_data = 16'h1234;
            write_and_check(0, 12'h200, 9'h20, test_data, 2'b00);

            // Read with CAS=2
            read_and_check(0, 12'h200, 9'h20, test_data, 2, 0);
        end
    endtask

    // Test: read_with_auto_precharge
    task automatic test_read_auto_precharge;
        reg [DATA_BITS-1:0] test_data;
        begin
            $display("Running test_read_auto_precharge...");
            init_dut();

            // Write test data
            test_data = 16'hDEAD;
            write_and_check(0, 12'h300, 9'h30, test_data, 2'b00);

            // Read with auto precharge
            read_and_check(0, 12'h300, 9'h30, test_data, 3, 1);
        end
    endtask

    // Test: read_without_auto_precharge
    task automatic test_read_without_auto_precharge;
        reg [DATA_BITS-1:0] test_data;
        begin
            $display("Running test_read_without_auto_precharge...");
            init_dut();

            // Write test data
            test_data = 16'hBEEF;
            write_and_check(0, 12'h400, 9'h40, test_data, 2'b00);

            // Read without auto precharge
            read_and_check(0, 12'h400, 9'h40, test_data, 3, 0);
        end
    endtask

    // Test: read_bank0
    task automatic test_read_bank0;
        reg [DATA_BITS-1:0] test_data;
        begin
            $display("Running test_read_bank0...");
            init_dut();

            test_data = 16'hB0B0;
            write_and_check(0, 12'h500, 9'h50, test_data, 2'b00);
            read_and_check(0, 12'h500, 9'h50, test_data, 3, 0);
        end
    endtask

    // Test: read_bank1
    task automatic test_read_bank1;
        reg [DATA_BITS-1:0] test_data;
        begin
            $display("Running test_read_bank1...");
            init_dut();

            test_data = 16'hB1B1;
            write_and_check(1, 12'h600, 9'h60, test_data, 2'b00);
            read_and_check(1, 12'h600, 9'h60, test_data, 3, 0);
        end
    endtask

    // Test: read_bank2
    task automatic test_read_bank2;
        reg [DATA_BITS-1:0] test_data;
        begin
            $display("Running test_read_bank2...");
            init_dut();

            test_data = 16'hB2B2;
            write_and_check(2, 12'h700, 9'h70, test_data, 2'b00);
            read_and_check(2, 12'h700, 9'h70, test_data, 3, 0);
        end
    endtask

    // Test: read_bank3
    task automatic test_read_bank3;
        reg [DATA_BITS-1:0] test_data;
        begin
            $display("Running test_read_bank3...");
            init_dut();

            test_data = 16'hB3B3;
            write_and_check(3, 12'h800, 9'h80, test_data, 2'b00);
            read_and_check(3, 12'h800, 9'h80, test_data, 3, 0);
        end
    endtask

    // Test: read_transfer_bank0 (read from bank0 after writing to bank1)
    task automatic test_read_transfer_bank0;
        reg [DATA_BITS-1:0] test_data0, test_data1;
        begin
            $display("Running test_read_transfer_bank0...");
            init_dut();

            test_data0 = 16'hAAAA;
            test_data1 = 16'hBBBB;

            // Write to bank1
            write_and_check(1, 12'h900, 9'h90, test_data1, 2'b00);

            // Write to bank0
            write_and_check(0, 12'hA00, 9'hA0, test_data0, 2'b00);

            // Read from bank0
            read_and_check(0, 12'hA00, 9'hA0, test_data0, 3, 0);
        end
    endtask

    // Test: read_transfer_bank1
    task automatic test_read_transfer_bank1;
        reg [DATA_BITS-1:0] test_data0, test_data1;
        begin
            $display("Running test_read_transfer_bank1...");
            init_dut();

            test_data0 = 16'hCCCC;
            test_data1 = 16'hDDDD;

            // Write to bank0
            write_and_check(0, 12'hB00, 9'hB0, test_data0, 2'b00);

            // Write to bank1
            write_and_check(1, 12'hC00, 9'hC0, test_data1, 2'b00);

            // Read from bank1
            read_and_check(1, 12'hC00, 9'hC0, test_data1, 3, 0);
        end
    endtask

    // Test: read_transfer_bank2
    task automatic test_read_transfer_bank2;
        reg [DATA_BITS-1:0] test_data2, test_data3;
        begin
            $display("Running test_read_transfer_bank2...");
            init_dut();

            test_data2 = 16'hEEEE;
            test_data3 = 16'hFFFF;

            // Write to bank3
            write_and_check(3, 12'hD00, 9'hD0, test_data3, 2'b00);

            // Write to bank2
            write_and_check(2, 12'hE00, 9'hE0, test_data2, 2'b00);

            // Read from bank2
            read_and_check(2, 12'hE00, 9'hE0, test_data2, 3, 0);
        end
    endtask

    // Test: read_transfer_bank3
    task automatic test_read_transfer_bank3;
        reg [DATA_BITS-1:0] test_data2, test_data3;
        begin
            $display("Running test_read_transfer_bank3...");
            init_dut();

            test_data2 = 16'h2222;
            test_data3 = 16'h3333;

            // Write to bank2
            write_and_check(2, 12'hF00, 9'hF0, test_data2, 2'b00);

            // Write to bank3
            write_and_check(3, 12'h100, 9'h00, test_data3, 2'b00);

            // Read from bank3
            read_and_check(3, 12'h100, 9'h00, test_data3, 3, 0);
        end
    endtask

    // Main test sequence
    initial begin
        integer i, j;
        // Initialize expected memory
        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < MEM_SIZES; j = j + 1) begin
                exp_mem[i][j] = 16'hXXXX;
            end
        end

        // Run all tests
        test_read_cas3();
        test_read_cas2();
        test_read_auto_precharge();
        test_read_without_auto_precharge();
        test_read_bank0();
        test_read_bank1();
        test_read_bank2();
        test_read_bank3();
        test_read_transfer_bank0();
        test_read_transfer_bank1();
        test_read_transfer_bank2();
        test_read_transfer_bank3();

        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
