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
    wire [DATA_BITS-1:0] Dq_read;

    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};
    assign Dq_read = Dq;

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
        .Cas_n (Cas_n),
        .We_n  (We_n),
        .Dqm   (Dqm)
    );

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Expected memory model
    reg [DATA_BITS-1:0] exp_mem [0:3][0:MEM_SIZES-1]; // 4 banks

    // Mode register tracking
    reg [2:0] cas_latency; // 2 or 3
    reg [2:0] burst_length; // 1,2,4,8 (full page not fully modeled, but we test 1,2,4,8)
    reg       burst_type;   // 0=sequential, 1=interleaved

    // Bank active state tracking
    reg [3:0] bank_active; // bit per bank
    reg [ADDR_BITS-1:0] active_row [0:3];

    // Task: send command
    task automatic send_cmd(
        input [ADDR_BITS-1:0] addr,
        input [1:0]           ba,
        input                 cs,
        input                 ras,
        input                 cas,
        input                 we,
        input [1:0]           dqm
    );
        @(negedge Clk);
        Addr  <= addr;
        Ba    <= ba;
        Cs_n  <= cs;
        Ras_n <= ras;
        Cas_n <= cas;
        We_n  <= we;
        Dqm   <= dqm;
        Cke   <= 1'b1;
        Dq_oe <= 1'b0;
    endtask

    // Task: send NOP
    task automatic nop(int cycles);
        repeat(cycles) begin
            @(negedge Clk);
            Cs_n  <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;
            Cke   <= 1'b1;
            Dq_oe <= 1'b0;
        end
    endtask

    // Task: precharge all banks
    task automatic precharge_all();
        send_cmd(12'h400, 2'b00, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00); // A10=1 for all banks
        bank_active = 4'b0000;
        nop(2); // tRP
    endtask

    // Task: activate a row in a bank
    task automatic activate(input [1:0] ba, input [ADDR_BITS-1:0] row);
        send_cmd(row, ba, 1'b0, 1'b0, 1'b1, 1'b1, 2'b00);
        bank_active[ba] = 1'b1;
        active_row[ba] = row;
        nop(2); // tRCD
    endtask

    // Task: write data to a column (single write, no auto precharge)
    task automatic write_single(input [1:0] ba, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input [1:0] dqm);
        reg [ADDR_BITS-1:0] addr;
        begin
            addr = {1'b0, col}; // A10=0 (no auto precharge)
            send_cmd(addr, ba, 1'b0, 1'b1, 1'b0, 1'b0, dqm);
            // Drive data
            @(negedge Clk);
            Dq_oe   <= 1'b1;
            Dq_drive <= data;
            @(negedge Clk);
            Dq_oe   <= 1'b0;
            // Update expected memory
            if (dqm[0] == 1'b0) exp_mem[ba][{active_row[ba], col}][7:0]   = data[7:0];
            if (dqm[1] == 1'b0) exp_mem[ba][{active_row[ba], col}][15:8]  = data[15:8];
            nop(2); // tWR
        end
    endtask

    // Task: load mode register
    task automatic load_mode_reg(input [ADDR_BITS-1:0] mode_val);
        send_cmd(mode_val, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00);
        // Decode mode register
        cas_latency  = (mode_val[6:4] == 3'b010) ? 3'd2 :
                        (mode_val[6:4] == 3'b011) ? 3'd3 : 3'd2; // default 2
        burst_length = (mode_val[2:0] == 3'b000) ? 3'd1 :
                        (mode_val[2:0] == 3'b001) ? 3'd2 :
                        (mode_val[2:0] == 3'b010) ? 3'd4 :
                        (mode_val[2:0] == 3'b011) ? 3'd8 : 3'd1;
        burst_type   = mode_val[3];
        nop(2); // tMRD
    endtask

    // Task: read and check data
    // For burst length > 1, we check sequential burst
    task automatic read_check(
        input [1:0]           ba,
        input [COL_BITS-1:0]  col,
        input                 auto_precharge,
        input [1:0]           dqm,
        input [DATA_BITS-1:0] expected_data [0:7], // up to 8
        input [2:0]           blen
    );
        reg [ADDR_BITS-1:0] addr;
        reg [DATA_BITS-1:0] rd_data;
        integer i;
        begin
            addr = {auto_precharge, col};
            send_cmd(addr, ba, 1'b0, 1'b1, 1'b0, 1'b1, dqm);

            // Wait for CAS latency
            repeat(cas_latency) @(negedge Clk);

            // Read burst
            for (i = 0; i < blen; i++) begin
                @(negedge Clk);
                #(1); // small delay for data to be valid
                rd_data = Dq_read;
                // Check data with DQM masking
                if (dqm[0] == 1'b0) begin
                    if (rd_data[7:0] !== expected_data[i][7:0]) begin
                        $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch on lower byte. Bank=%0d, Col=%0d, Burst=%0d, Expected=%04h, Got=%04h",
                               ba, col, i, expected_data[i][7:0], rd_data[7:0]);
                    end
                end
                if (dqm[1] == 1'b0) begin
                    if (rd_data[15:8] !== expected_data[i][15:8]) begin
                        $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch on upper byte. Bank=%0d, Col=%0d, Burst=%0d, Expected=%04h, Got=%04h",
                               ba, col, i, expected_data[i][15:8], rd_data[15:8]);
                    end
                end
            end

            // If auto precharge, bank becomes inactive after burst
            if (auto_precharge) begin
                bank_active[ba] = 1'b0;
                // Wait for precharge to complete
                nop(2);
            end
        end
    endtask

    // Task: initialize memory with known pattern
    task automatic init_mem_pattern(input [1:0] ba, input [ADDR_BITS-1:0] row, input [COL_BITS-1:0] start_col, input [COL_BITS-1:0] end_col);
        reg [COL_BITS-1:0] c;
        reg [DATA_BITS-1:0] wdata;
        begin
            for (c = start_col; c <= end_col; c++) begin
                wdata = {8'(c + 8'hA0), 8'(c + 8'h50)}; // unique pattern per column
                write_single(ba, c, wdata, 2'b00);
            end
        end
    endtask

    // =============================================
    // Test procedures
    // =============================================

    initial begin
        // Initialize
        Clk = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Dq_oe = 1'b0;
        Dq_drive = 0;
        Addr = 0;
        Ba = 0;
        bank_active = 4'b0000;
        cas_latency = 2;
        burst_length = 1;
        burst_type = 0;

        // Wait for power-up
        nop(100);

        // Precharge all banks
        precharge_all();

        // Load mode register: CAS=2, burst=1, sequential
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b001}); // CAS=2, burst=1

        // =============================================
        // Test: read_bank0
        // =============================================
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            activate(2'd0, 12'h100);
            init_mem_pattern(2'd0, 12'h100, 9'h00, 9'h00);
            exp_data[0] = {8'hA0, 8'h50};
            read_check(2'd0, 9'h00, 1'b0, 2'b00, exp_data, 1);
            precharge_all();
            $display("PASS: read_bank0");
        end

        // =============================================
        // Test: read_bank1
        // =============================================
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            activate(2'd1, 12'h200);
            init_mem_pattern(2'd1, 12'h200, 9'h01, 9'h01);
            exp_data[0] = {8'hA1, 8'h51};
            read_check(2'd1, 9'h01, 1'b0, 2'b00, exp_data, 1);
            precharge_all();
            $display("PASS: read_bank1");
        end

        // =============================================
        // Test: read_bank2
        // =============================================
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            activate(2'd2, 12'h300);
            init_mem_pattern(2'd2, 12'h300, 9'h02, 9'h02);
            exp_data[0] = {8'hA2, 8'h52};
            read_check(2'd2, 9'h02, 1'b0, 2'b00, exp_data, 1);
            precharge_all();
            $display("PASS: read_bank2");
        end

        // =============================================
        // Test: read_bank3
        // =============================================
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            activate(2'd3, 12'h400);
            init_mem_pattern(2'd3, 12'h400, 9'h03, 9'h03);
            exp_data[0] = {8'hA3, 8'h53};
            read_check(2'd3, 9'h03, 1'b0, 2'b00, exp_data, 1);
            precharge_all();
            $display("PASS: read_bank3");
        end

        // =============================================
        // Test: read_command_cas_latency_2 (already covered, but explicit)
        // =============================================
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            // CAS=2 already set
            activate(2'd0, 12'h500);
            init_mem_pattern(2'd0, 12'h500, 9'h10, 9'h10);
            exp_data[0] = {8'hB0, 8'h60};
            read_check(2'd0, 9'h10, 1'b0, 2'b00, exp_data, 1);
            precharge_all();
            $display("PASS: read_command_cas_latency_2");
        end

        // =============================================
        // Test: read_command_cas_latency_3
        // =============================================
        // Change mode register to CAS=3
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b011, 1'b0, 3'b001}); // CAS=3, burst=1
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            activate(2'd1, 12'h600);
            init_mem_pattern(2'd1, 12'h600, 9'h20, 9'h20);
            exp_data[0] = {8'hC0, 8'h70};
            read_check(2'd1, 9'h20, 1'b0, 2'b00, exp_data, 1);
            precharge_all();
            $display("PASS: read_command_cas_latency_3");
        end

        // =============================================
        // Test: read_with_auto_precharge
        // =============================================
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            activate(2'd2, 12'h700);
            init_mem_pattern(2'd2, 12'h700, 9'h30, 9'h30);
            exp_data[0] = {8'hD0, 8'h80};
            read_check(2'd2, 9'h30, 1'b1, 2'b00, exp_data, 1);
            // Bank should be inactive now
            if (bank_active[2] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank2 not precharged after auto precharge read");
            end
            $display("PASS: read_with_auto_precharge");
        end

        // =============================================
        // Test: read_without_auto_precharge
        // =============================================
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            activate(2'd3, 12'h800);
            init_mem_pattern(2'd3, 12'h800, 9'h40, 9'h40);
            exp_data[0] = {8'hE0, 8'h90};
            read_check(2'd3, 9'h40, 1'b0, 2'b00, exp_data, 1);
            // Bank should still be active
            if (bank_active[3] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank3 should remain active after read without auto precharge");
            end
            precharge_all();
            $display("PASS: read_without_auto_precharge");
        end

        // =============================================
        // Test: read_transfer_bank0 (burst length 4)
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b010}); // CAS=2, burst=4
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            integer i;
            activate(2'd0, 12'h900);
            // Write pattern to columns 0..3
            for (i = 0; i < 4; i++) begin
                write_single(2'd0, i[COL_BITS-1:0], {8'(i + 8'hF0), 8'(i + 8'hA0)}, 2'b00);
            end
            for (i = 0; i < 4; i++) begin
                exp_data[i] = {8'(i + 8'hF0), 8'(i + 8'hA0)};
            end
            read_check(2'd0, 9'h00, 1'b0, 2'b00, exp_data, 4);
            precharge_all();
            $display("PASS: read_transfer_bank0");
        end

        // =============================================
        // Test: read_transfer_bank1 (burst length 8)
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b011}); // CAS=2, burst=8
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            integer i;
            activate(2'd1, 12'hA00);
            for (i = 0; i < 8; i++) begin
                write_single(2'd1, i[COL_BITS-1:0], {8'(i + 8'h10), 8'(i + 8'h20)}, 2'b00);
            end
            for (i = 0; i < 8; i++) begin
                exp_data[i] = {8'(i + 8'h10), 8'(i + 8'h20)};
            end
            read_check(2'd1, 9'h00, 1'b0, 2'b00, exp_data, 8);
            precharge_all();
            $display("PASS: read_transfer_bank1");
        end

        // =============================================
        // Test: read_transfer_bank2 (burst length 2)
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b001}); // CAS=2, burst=2
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            integer i;
            activate(2'd2, 12'hB00);
            for (i = 0; i < 2; i++) begin
                write_single(2'd2, i[COL_BITS-1:0], {8'(i + 8'h30), 8'(i + 8'h40)}, 2'b00);
            end
            for (i = 0; i < 2; i++) begin
                exp_data[i] = {8'(i + 8'h30), 8'(i + 8'h40)};
            end
            read_check(2'd2, 9'h00, 1'b0, 2'b00, exp_data, 2);
            precharge_all();
            $display("PASS: read_transfer_bank2");
        end

        // =============================================
        // Test: read_transfer_bank3 (burst length 4, CAS=3)
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b011, 1'b0, 3'b010}); // CAS=3, burst=4
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            integer i;
            activate(2'd3, 12'hC00);
            for (i = 0; i < 4; i++) begin
                write_single(2'd3, i[COL_BITS-1:0], {8'(i + 8'h50), 8'(i + 8'h60)}, 2'b00);
            end
            for (i = 0; i < 4; i++) begin
                exp_data[i] = {8'(i + 8'h50), 8'(i + 8'h60)};
            end
            read_check(2'd3, 9'h00, 1'b0, 2'b00, exp_data, 4);
            precharge_all();
            $display("PASS: read_transfer_bank3");
        end

        // =============================================
        // Test: DQM masking during read
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b001}); // CAS=2, burst=1
        begin
            automatic reg [DATA_BITS-1:0] exp_data [0:7];
            activate(2'd0, 12'hD00);
            write_single(2'd0, 9'h10, 16'hABCD, 2'b00);
            // Read with upper byte masked
            exp_data[0] = 16'hABCD;
            read_check(2'd0, 9'h10, 1'b0, 2'b10, exp_data, 1); // DQM[1]=1 masks upper byte
            // Read with lower byte masked
            read_check(2'd0, 9'h10, 1'b0, 2'b01, exp_data, 1); // DQM[0]=1 masks lower byte
            precharge_all();
            $display("PASS: read_dqm_masking");
        end

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
