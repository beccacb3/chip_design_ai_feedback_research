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
    reg                  Dq_oe;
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
    reg [DATA_BITS-1:0] exp_mem [0:3][0:MEM_SIZES-1];

    // Mode register tracking
    reg [2:0] cas_latency;
    reg [2:0] burst_length;
    reg       burst_type;

    // Bank active state tracking
    reg [3:0] bank_active;
    reg [ADDR_BITS-1:0] active_row [0:3];

    // Temporary arrays for read data checking (module-level to avoid automatic in blocks)
    reg [DATA_BITS-1:0] exp_data_arr [0:7];
    integer exp_data_idx;

    // Task: send command
    task automatic send_cmd;
        input [ADDR_BITS-1:0] addr;
        input [1:0]           ba;
        input                 cs;
        input                 ras;
        input                 cas;
        input                 we;
        input [1:0]           dqm;
        begin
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
        end
    endtask

    // Task: send NOP
    task automatic nop;
        input int cycles;
        integer i;
        begin
            for (i = 0; i < cycles; i++) begin
                @(negedge Clk);
                Cs_n  <= 1'b1;
                Ras_n <= 1'b1;
                Cas_n <= 1'b1;
                We_n  <= 1'b1;
                Cke   <= 1'b1;
                Dq_oe <= 1'b0;
            end
        end
    endtask

    // Task: precharge all banks
    task automatic precharge_all;
        begin
            send_cmd(12'h400, 2'b00, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00);
            bank_active = 4'b0000;
            nop(2);
        end
    endtask

    // Task: activate a row in a bank
    task automatic activate;
        input [1:0] ba;
        input [ADDR_BITS-1:0] row;
        begin
            send_cmd(row, ba, 1'b0, 1'b0, 1'b1, 1'b1, 2'b00);
            bank_active[ba] = 1'b1;
            active_row[ba] = row;
            nop(2);
        end
    endtask

    // Task: write data to a column (single write, no auto precharge)
    task automatic write_single;
        input [1:0] ba;
        input [COL_BITS-1:0] col;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm;
        reg [ADDR_BITS-1:0] addr;
        reg [ADDR_BITS-1:0] row_addr;
        reg [DATA_BITS-1:0] mem_addr;
        begin
            addr = {1'b0, col};
            send_cmd(addr, ba, 1'b0, 1'b1, 1'b0, 1'b0, dqm);
            @(negedge Clk);
            Dq_oe   <= 1'b1;
            Dq_drive <= data;
            @(negedge Clk);
            Dq_oe   <= 1'b0;
            row_addr = active_row[ba];
            mem_addr = {row_addr, col};
            if (dqm[0] == 1'b0) exp_mem[ba][mem_addr][7:0]   = data[7:0];
            if (dqm[1] == 1'b0) exp_mem[ba][mem_addr][15:8]  = data[15:8];
            nop(2);
        end
    endtask

    // Task: load mode register
    task automatic load_mode_reg;
        input [ADDR_BITS-1:0] mode_val;
        begin
            send_cmd(mode_val, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00);
            case (mode_val[6:4])
                3'b010: cas_latency = 3'd2;
                3'b011: cas_latency = 3'd3;
                default: cas_latency = 3'd2;
            endcase
            case (mode_val[2:0])
                3'b000: burst_length = 3'd1;
                3'b001: burst_length = 3'd2;
                3'b010: burst_length = 3'd4;
                3'b011: burst_length = 3'd8;
                default: burst_length = 3'd1;
            endcase
            burst_type = mode_val[3];
            nop(2);
        end
    endtask

    // Task: read and check data
    task automatic read_check;
        input [1:0]           ba;
        input [COL_BITS-1:0]  col;
        input                 auto_precharge;
        input [1:0]           dqm;
        input [2:0]           blen;
        reg [ADDR_BITS-1:0] addr;
        reg [DATA_BITS-1:0] rd_data;
        reg [DATA_BITS-1:0] exp_val;
        reg [ADDR_BITS-1:0] row_addr;
        reg [DATA_BITS-1:0] mem_addr;
        integer i;
        begin
            addr = {auto_precharge, col};
            send_cmd(addr, ba, 1'b0, 1'b1, 1'b0, 1'b1, dqm);

            repeat(cas_latency) @(negedge Clk);

            for (i = 0; i < blen; i++) begin
                @(negedge Clk);
                #1;
                rd_data = Dq_read;
                row_addr = active_row[ba];
                mem_addr = {row_addr, col} + i[ADDR_BITS+COL_BITS-1:0];
                exp_val = exp_mem[ba][mem_addr];

                if (dqm[0] == 1'b0) begin
                    if (rd_data[7:0] !== exp_val[7:0]) begin
                        $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch on lower byte. Bank=%0d, Col=%0d, Burst=%0d, Expected=%02h, Got=%02h",
                               ba, col, i, exp_val[7:0], rd_data[7:0]);
                    end
                end
                if (dqm[1] == 1'b0) begin
                    if (rd_data[15:8] !== exp_val[15:8]) begin
                        $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch on upper byte. Bank=%0d, Col=%0d, Burst=%0d, Expected=%02h, Got=%02h",
                               ba, col, i, exp_val[15:8], rd_data[15:8]);
                    end
                end
            end

            if (auto_precharge) begin
                bank_active[ba] = 1'b0;
                nop(2);
            end
        end
    endtask

    // Task: initialize memory with known pattern
    task automatic init_mem_pattern;
        input [1:0] ba;
        input [ADDR_BITS-1:0] row;
        input [COL_BITS-1:0] start_col;
        input [COL_BITS-1:0] end_col;
        reg [COL_BITS-1:0] c;
        reg [DATA_BITS-1:0] wdata;
        begin
            for (c = start_col; c <= end_col; c++) begin
                wdata = {8'(c + 8'hA0), 8'(c + 8'h50)};
                write_single(ba, c, wdata, 2'b00);
            end
        end
    endtask

    // =============================================
    // Test procedures
    // =============================================

    initial begin
        integer i;
        reg [DATA_BITS-1:0] wdata;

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
        cas_latency = 3'd2;
        burst_length = 3'd1;
        burst_type = 1'b0;

        // Wait for power-up
        nop(100);

        // Precharge all banks
        precharge_all();

        // Load mode register: CAS=2, burst=1, sequential
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b001});

        // =============================================
        // Test: read_bank0
        // =============================================
        begin
            activate(2'd0, 12'h100);
            init_mem_pattern(2'd0, 12'h100, 9'h00, 9'h00);
            read_check(2'd0, 9'h00, 1'b0, 2'b00, 3'd1);
            precharge_all();
            $display("PASS: read_bank0");
        end

        // =============================================
        // Test: read_bank1
        // =============================================
        begin
            activate(2'd1, 12'h200);
            init_mem_pattern(2'd1, 12'h200, 9'h01, 9'h01);
            read_check(2'd1, 9'h01, 1'b0, 2'b00, 3'd1);
            precharge_all();
            $display("PASS: read_bank1");
        end

        // =============================================
        // Test: read_bank2
        // =============================================
        begin
            activate(2'd2, 12'h300);
            init_mem_pattern(2'd2, 12'h300, 9'h02, 9'h02);
            read_check(2'd2, 9'h02, 1'b0, 2'b00, 3'd1);
            precharge_all();
            $display("PASS: read_bank2");
        end

        // =============================================
        // Test: read_bank3
        // =============================================
        begin
            activate(2'd3, 12'h400);
            init_mem_pattern(2'd3, 12'h400, 9'h03, 9'h03);
            read_check(2'd3, 9'h03, 1'b0, 2'b00, 3'd1);
            precharge_all();
            $display("PASS: read_bank3");
        end

        // =============================================
        // Test: read_command_cas_latency_2
        // =============================================
        begin
            activate(2'd0, 12'h500);
            init_mem_pattern(2'd0, 12'h500, 9'h10, 9'h10);
            read_check(2'd0, 9'h10, 1'b0, 2'b00, 3'd1);
            precharge_all();
            $display("PASS: read_command_cas_latency_2");
        end

        // =============================================
        // Test: read_command_cas_latency_3
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b011, 1'b0, 3'b001});
        begin
            activate(2'd1, 12'h600);
            init_mem_pattern(2'd1, 12'h600, 9'h20, 9'h20);
            read_check(2'd1, 9'h20, 1'b0, 2'b00, 3'd1);
            precharge_all();
            $display("PASS: read_command_cas_latency_3");
        end

        // =============================================
        // Test: read_with_auto_precharge
        // =============================================
        begin
            activate(2'd2, 12'h700);
            init_mem_pattern(2'd2, 12'h700, 9'h30, 9'h30);
            read_check(2'd2, 9'h30, 1'b1, 2'b00, 3'd1);
            if (bank_active[2] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank2 not precharged after auto precharge read");
            end
            $display("PASS: read_with_auto_precharge");
        end

        // =============================================
        // Test: read_without_auto_precharge
        // =============================================
        begin
            activate(2'd3, 12'h800);
            init_mem_pattern(2'd3, 12'h800, 9'h40, 9'h40);
            read_check(2'd3, 9'h40, 1'b0, 2'b00, 3'd1);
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
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b010});
        begin
            activate(2'd0, 12'h900);
            for (i = 0; i < 4; i++) begin
                wdata = {8'(i + 8'hF0), 8'(i + 8'hA0)};
                write_single(2'd0, i[COL_BITS-1:0], wdata, 2'b00);
            end
            read_check(2'd0, 9'h00, 1'b0, 2'b00, 3'd4);
            precharge_all();
            $display("PASS: read_transfer_bank0");
        end

        // =============================================
        // Test: read_transfer_bank1 (burst length 8)
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b011});
        begin
            activate(2'd1, 12'hA00);
            for (i = 0; i < 8; i++) begin
                wdata = {8'(i + 8'h10), 8'(i + 8'h20)};
                write_single(2'd1, i[COL_BITS-1:0], wdata, 2'b00);
            end
            read_check(2'd1, 9'h00, 1'b0, 2'b00, 3'd8);
            precharge_all();
            $display("PASS: read_transfer_bank1");
        end

        // =============================================
        // Test: read_transfer_bank2 (burst length 2)
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b001});
        begin
            activate(2'd2, 12'hB00);
            for (i = 0; i < 2; i++) begin
                wdata = {8'(i + 8'h30), 8'(i + 8'h40)};
                write_single(2'd2, i[COL_BITS-1:0], wdata, 2'b00);
            end
            read_check(2'd2, 9'h00, 1'b0, 2'b00, 3'd2);
            precharge_all();
            $display("PASS: read_transfer_bank2");
        end

        // =============================================
        // Test: read_transfer_bank3 (burst length 4, CAS=3)
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b011, 1'b0, 3'b010});
        begin
            activate(2'd3, 12'hC00);
            for (i = 0; i < 4; i++) begin
                wdata = {8'(i + 8'h50), 8'(i + 8'h60)};
                write_single(2'd3, i[COL_BITS-1:0], wdata, 2'b00);
            end
            read_check(2'd3, 9'h00, 1'b0, 2'b00, 3'd4);
            precharge_all();
            $display("PASS: read_transfer_bank3");
        end

        // =============================================
        // Test: DQM masking during read
        // =============================================
        precharge_all();
        load_mode_reg({3'b000, 1'b0, 3'b010, 1'b0, 3'b001});
        begin
            activate(2'd0, 12'hD00);
            write_single(2'd0, 9'h10, 16'hABCD, 2'b00);
            read_check(2'd0, 9'h10, 1'b0, 2'b10, 3'd1);
            read_check(2'd0, 9'h10, 1'b0, 2'b01, 3'd1);
            precharge_all();
            $display("PASS: read_dqm_masking");
        end

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
