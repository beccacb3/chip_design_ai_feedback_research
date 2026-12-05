`timescale 1ns/1ps

module tb_REQ_BURST_OPERATION;
    // DUT interface
    wire [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] dq_drive;
    logic [15:0] read_data_value;
    logic [15:0] expected_data;
    logic [15:0] mem_model [0:3][0:4095][0:511]; // [bank][row][col]
    logic [11:0] active_row [0:3];
    logic        bank_active [0:3];
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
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
    
    // Drive Dq through continuous assignment
    assign Dq = dq_drive;
    
    // Task to initialize memory
    task init_memory();
        integer b, r, c;
        for (b = 0; b < 4; b++) begin
            for (r = 0; r < 4096; r++) begin
                for (c = 0; c < 512; c++) begin
                    mem_model[b][r][c] = 16'h0000;
                end
            end
            active_row[b] = 12'h000;
            bank_active[b] = 0;
        end
    endtask
    
    // Task to issue command
    task issue_cmd(input logic cs, ras, cas, we, input logic [1:0] ba, input logic [11:0] addr);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        Ba = ba;
        Addr = addr;
        Cke = 1;
        Dqm = 2'b00;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to load mode register
    task load_mode_reg(input logic [11:0] mode);
        issue_cmd(0, 0, 0, 0, 2'b00, mode);
        #20; // tMRD
    endtask
    
    // Task to activate bank
    task activate_bank(input logic [1:0] ba, input logic [11:0] row);
        issue_cmd(0, 0, 1, 1, ba, row);
        active_row[ba] = row;
        bank_active[ba] = 1;
        #20; // tRCD
    endtask
    
    // Task to precharge bank
    task precharge_bank(input logic [1:0] ba);
        issue_cmd(0, 0, 1, 0, ba, 12'h400); // A10=1 for all banks
        bank_active[ba] = 0;
        #20; // tRP
    endtask
    
    // Task to write data
    task write_data(input logic [1:0] ba, input logic [11:0] col, input logic [15:0] data, input logic [1:0] dqm);
        @(negedge Clk);
        Cs_n = 0;
        Ras_n = 1;
        Cas_n = 0;
        We_n = 0;
        Ba = ba;
        Addr = {3'b000, col[8:0]};
        Dqm = dqm;
        dq_drive = data;
        Cke = 1;
        @(posedge Clk);
        #1;
        dq_drive = 16'hZ;
    endtask
    
    // Task to issue read command
    task issue_read(input logic [1:0] ba, input logic [11:0] col, input logic [1:0] dqm);
        @(negedge Clk);
        Cs_n = 0;
        Ras_n = 1;
        Cas_n = 0;
        We_n = 1;
        Ba = ba;
        Addr = {3'b000, col[8:0]};
        Dqm = dqm;
        Cke = 1;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to wait for read data
    task wait_read_data(output logic [15:0] data, input integer latency);
        integer i;
        for (i = 0; i < latency; i++) begin
            @(posedge Clk);
        end
        #1;
        data = Dq;
    endtask
    
    // Task to check burst read
    task check_burst_read(input logic [1:0] ba, input logic [11:0] start_col, input integer burst_len, input logic sequential);
        integer i;
        logic [11:0] col;
        logic [15:0] expected;
        logic [15:0] actual;
        
        for (i = 0; i < burst_len; i++) begin
            if (sequential) begin
                col = start_col + i;
            end else begin
                // Interleaved addressing
                case (burst_len)
                    2: col = {start_col[11:1], i[0]};
                    4: col = {start_col[11:2], i[1:0]};
                    8: col = {start_col[11:3], i[2:0]};
                    default: col = start_col + i;
                endcase
            end
            expected = mem_model[ba][active_row[ba]][col[8:0]];
            wait_read_data(actual, 1);
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] Read burst mismatch at position %0d: expected %h, got %h", i, expected, actual);
            end
        end
    endtask
    
    // Task to check burst write
    task check_burst_write(input logic [1:0] ba, input logic [11:0] start_col, input integer burst_len, input logic sequential);
        integer i;
        logic [11:0] col;
        logic [15:0] data;
        
        for (i = 0; i < burst_len; i++) begin
            if (sequential) begin
                col = start_col + i;
            end else begin
                // Interleaved addressing
                case (burst_len)
                    2: col = {start_col[11:1], i[0]};
                    4: col = {start_col[11:2], i[1:0]};
                    8: col = {start_col[11:3], i[2:0]};
                    default: col = start_col + i;
                endcase
            end
            data = 16'hA000 + i;
            mem_model[ba][active_row[ba]][col[8:0]] = data;
            write_data(ba, col, data, 2'b00);
        end
    endtask
    
    // Test scenarios
    initial begin
        integer i;
        logic [15:0] test_data;
        
        // Initialize
        init_memory();
        Cke = 1;
        Dqm = 2'b00;
        dq_drive = 16'hZ;
        
        // Test 1: Sequential burst length 1 (read)
        load_mode_reg(12'b000_000_000_001); // BL=1, sequential
        activate_bank(2'b00, 12'h000);
        mem_model[0][12'h000][10] = 16'h1234;
        issue_read(2'b00, 12'h00A, 2'b00);
        check_burst_read(2'b00, 12'h00A, 1, 1);
        precharge_bank(2'b00);
        
        // Test 2: Write burst length 1
        load_mode_reg(12'b000_000_000_001); // BL=1
        activate_bank(2'b01, 12'h100);
        check_burst_write(2'b01, 12'h010, 1, 1);
        precharge_bank(2'b01);
        
        // Test 3: Sequential burst length 2 (read)
        load_mode_reg(12'b000_000_000_010); // BL=2, sequential
        activate_bank(2'b10, 12'h200);
        mem_model[2][12'h200][20] = 16'h1111;
        mem_model[2][12'h200][21] = 16'h2222;
        issue_read(2'b10, 12'h014, 2'b00);
        check_burst_read(2'b10, 12'h014, 2, 1);
        precharge_bank(2'b10);
        
        // Test 4: Write burst length 2
        load_mode_reg(12'b000_000_000_010); // BL=2
        activate_bank(2'b11, 12'h300);
        check_burst_write(2'b11, 12'h030, 2, 1);
        precharge_bank(2'b11);
        
        // Test 5: Sequential burst length 4 (read)
        load_mode_reg(12'b000_000_000_011); // BL=4, sequential
        activate_bank(2'b00, 12'h400);
        for (i = 0; i < 4; i++) begin
            mem_model[0][12'h400][40+i] = 16'h3000 + i;
        end
        issue_read(2'b00, 12'h028, 2'b00);
        check_burst_read(2'b00, 12'h028, 4, 1);
        precharge_bank(2'b00);
        
        // Test 6: Write burst length 4
        load_mode_reg(12'b000_000_000_011); // BL=4
        activate_bank(2'b01, 12'h500);
        check_burst_write(2'b01, 12'h050, 4, 1);
        precharge_bank(2'b01);
        
        // Test 7: Sequential burst length 8 (read)
        load_mode_reg(12'b000_000_000_111); // BL=8, sequential
        activate_bank(2'b10, 12'h600);
        for (i = 0; i < 8; i++) begin
            mem_model[2][12'h600][60+i] = 16'h4000 + i;
        end
        issue_read(2'b10, 12'h03C, 2'b00);
        check_burst_read(2'b10, 12'h03C, 8, 1);
        precharge_bank(2'b10);
        
        // Test 8: Write burst length 8
        load_mode_reg(12'b000_000_000_111); // BL=8
        activate_bank(2'b11, 12'h700);
        check_burst_write(2'b11, 12'h070, 8, 1);
        precharge_bank(2'b11);
        
        // Test 9: Interleaved burst length 2 (read)
        load_mode_reg(12'b000_000_001_010); // BL=2, interleaved
        activate_bank(2'b00, 12'h800);
        mem_model[0][12'h800][80] = 16'h5000;
        mem_model[0][12'h800][81] = 16'h5001;
        issue_read(2'b00, 12'h050, 2'b00);
        check_burst_read(2'b00, 12'h050, 2, 0);
        precharge_bank(2'b00);
        
        // Test 10: Interleaved burst length 4 (read)
        load_mode_reg(12'b000_000_001_011); // BL=4, interleaved
        activate_bank(2'b01, 12'h900);
        for (i = 0; i < 4; i++) begin
            mem_model[1][12'h900][90+i] = 16'h6000 + i;
        end
        issue_read(2'b01, 12'h05A, 2'b00);
        check_burst_read(2'b01, 12'h05A, 4, 0);
        precharge_bank(2'b01);
        
        // Test 11: Interleaved burst length 8 (read)
        load_mode_reg(12'b000_000_001_111); // BL=8, interleaved
        activate_bank(2'b10, 12'hA00);
        for (i = 0; i < 8; i++) begin
            mem_model[2][12'hA00][100+i] = 16'h7000 + i;
        end
        issue_read(2'b10, 12'h064, 2'b00);
        check_burst_read(2'b10, 12'h064, 8, 0);
        precharge_bank(2'b10);
        
        // Test 12: Interleaved write burst
        load_mode_reg(12'b000_000_001_011); // BL=4, interleaved
        activate_bank(2'b11, 12'hB00);
        check_burst_write(2'b11, 12'h0B0, 4, 0);
        precharge_bank(2'b11);
        
        // Test 13: Sequential write burst
        load_mode_reg(12'b000_000_000_100); // BL=4, sequential
        activate_bank(2'b00, 12'hC00);
        check_burst_write(2'b00, 12'h0C0, 4, 1);
        precharge_bank(2'b00);
        
        // Test 14: Burst counter at 1 (single location)
        load_mode_reg(12'b000_000_000_001); // BL=1
        activate_bank(2'b01, 12'hD00);
        mem_model[1][12'hD00][200] = 16'hABCD;
        issue_read(2'b01, 12'h0C8, 2'b00);
        check_burst_read(2'b01, 12'h0C8, 1, 1);
        precharge_bank(2'b01);
        
        // Test 15: Burst counter at 2
        load_mode_reg(12'b000_000_000_010); // BL=2
        activate_bank(2'b10, 12'hE00);
        mem_model[2][12'hE00][210] = 16'h1111;
        mem_model[2][12'hE00][211] = 16'h2222;
        issue_read(2'b10, 12'h0D2, 2'b00);
        check_burst_read(2'b10, 12'h0D2, 2, 1);
        precharge_bank(2'b10);
        
        // Test 16: Burst counter at 4
        load_mode_reg(12'b000_000_000_011); // BL=4
        activate_bank(2'b11, 12'hF00);
        for (i = 0; i < 4; i++) begin
            mem_model[3][12'hF00][220+i] = 16'h8000 + i;
        end
        issue_read(2'b11, 12'h0DC, 2'b00);
        check_burst_read(2'b11, 12'h0DC, 4, 1);
        precharge_bank(2'b11);
        
        // Test 17: Burst counter at 8
        load_mode_reg(12'b000_000_000_111); // BL=8
        activate_bank(2'b00, 12'h000);
        for (i = 0; i < 8; i++) begin
            mem_model[0][12'h000][230+i] = 16'h9000 + i;
        end
        issue_read(2'b00, 12'h0E6, 2'b00);
        check_burst_read(2'b00, 12'h0E6, 8, 1);
        precharge_bank(2'b00);
        
        // Test 18: Write burst length 2
        load_mode_reg(12'b000_000_000_010); // BL=2
        activate_bank(2'b01, 12'h100);
        check_burst_write(2'b01, 12'h0F0, 2, 1);
        precharge_bank(2'b01);
        
        // Test 19: Write burst length 4
        load_mode_reg(12'b000_000_000_011); // BL=4
        activate_bank(2'b10, 12'h200);
        check_burst_write(2'b10, 12'h100, 4, 1);
        precharge_bank(2'b10);
        
        // Test 20: Write burst length 8
        load_mode_reg(12'b000_000_000_111); // BL=8
        activate_bank(2'b11, 12'h300);
        check_burst_write(2'b11, 12'h110, 8, 1);
        precharge_bank(2'b11);
        
        $display("PASS: [REQ_BURST_OPERATION]");
        $finish;
    end

endmodule
