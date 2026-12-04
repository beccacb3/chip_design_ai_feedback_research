`timescale 1ns/1ps

module tb_REQ_BURST_OPERATION;
    // DUT interface
    tri [15:0] Dq;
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
    logic [15:0] expected_data;
    logic [15:0] read_data;
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    int          burst_length;
    int          burst_type;
    int          cas_latency;
    int          errors;
    
    // Data driving control
    logic [15:0] write_data_bus;
    logic        drive_data;
    assign Dq = drive_data ? write_data_bus : 16'hZ;
    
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
    
    // Task to initialize signals
    task initialize_signals();
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 12'h000;
        Ba = 2'b00;
        drive_data = 0;
        write_data_bus = 16'h0000;
    endtask
    
    // Task to issue a command
    task issue_command(input logic cs, ras, cas, we, input logic [11:0] addr, input logic [1:0] ba);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        Addr = addr;
        Ba = ba;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to load mode register
    task load_mode_reg(input int cas_lat, input int burst_len, input int burst_type);
        logic [11:0] mode_reg_val;
        // Mode register format: [6:4] CAS latency, [2:0] burst length, [3] burst type
        mode_reg_val = 12'h000;
        mode_reg_val[6:4] = cas_lat[2:0];
        mode_reg_val[3] = burst_type;
        mode_reg_val[2:0] = burst_len[2:0];
        issue_command(0, 0, 0, 0, mode_reg_val, 2'b00);
        // Wait for tMRD
        repeat(2) @(posedge Clk);
    endtask
    
    // Task to activate a row
    task activate_row(input logic [1:0] bank_sel, input logic [11:0] row);
        issue_command(0, 0, 1, 1, row, bank_sel);
        // Wait for tRCD
        repeat(2) @(posedge Clk);
    endtask
    
    // Task to precharge a bank
    task precharge_bank(input logic [1:0] bank_sel);
        issue_command(0, 0, 1, 0, 12'h400, bank_sel); // A10=1 for all banks
        // Wait for tRP
        repeat(2) @(posedge Clk);
    endtask
    
    // Task to perform write burst
    task write_burst(input logic [1:0] bank_sel, input logic [8:0] col, input logic [127:0] data, input int len);
        int i;
        logic [15:0] temp_data;
        // Issue write command
        issue_command(0, 1, 0, 0, {3'b000, col}, bank_sel);
        // Write data for burst length
        for (i = 0; i < len; i++) begin
            @(negedge Clk);
            temp_data = data[i*16 +: 16];
            write_data_bus = temp_data;
            drive_data = 1;
            Dqm = 2'b00;
            @(posedge Clk);
            #1;
        end
        drive_data = 0;
    endtask
    
    // Task to perform read burst
    task read_burst(input logic [1:0] bank_sel, input logic [8:0] col, output logic [127:0] data, input int len);
        int i;
        // Issue read command
        issue_command(0, 1, 0, 1, {3'b000, col}, bank_sel);
        // Wait for CAS latency
        repeat(cas_latency) @(posedge Clk);
        // Read data for burst length
        for (i = 0; i < len; i++) begin
            @(negedge Clk);
            data[i*16 +: 16] = Dq;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check burst operation
    task check_burst(input int burst_len, input int burst_type, input string scenario);
        logic [127:0] write_data;
        logic [127:0] read_data_arr;
        logic [8:0]  start_col;
        logic [8:0]  expected_col;
        logic [2:0]  temp_addr;
        int i;
        
        // Initialize test data
        for (i = 0; i < 8; i++) begin
            write_data[i*16 +: 16] = 16'hA000 + i;
        end
        
        // Setup mode register
        load_mode_reg(2, burst_len, burst_type);
        
        // Activate row
        row_addr = 12'h123;
        activate_row(2'b00, row_addr);
        
        // Test write burst
        start_col = 9'h010;
        write_burst(2'b00, start_col, write_data, burst_len);
        
        // Precharge and re-activate for read
        precharge_bank(2'b00);
        activate_row(2'b00, row_addr);
        
        // Test read burst
        read_burst(2'b00, start_col, read_data_arr, burst_len);
        
        // Verify read data
        for (i = 0; i < burst_len; i++) begin
            // Calculate expected column based on burst type
            if (burst_type == 0) begin // Sequential
                expected_col = start_col + i;
            end else begin // Interleaved
                case (burst_len)
                    2: begin
                        temp_addr = {2'b00, start_col[0] ^ i[0]};
                        expected_col = {start_col[8:1], temp_addr[0]};
                    end
                    4: begin
                        temp_addr = (start_col[1:0] + i[1:0]) % 4;
                        expected_col = {start_col[8:2], temp_addr[1:0]};
                    end
                    8: begin
                        temp_addr = (start_col[2:0] + i[2:0]) % 8;
                        expected_col = {start_col[8:3], temp_addr[2:0]};
                    end
                    default: expected_col = start_col;
                endcase
            end
            
            if (read_data_arr[i*16 +: 16] !== write_data[i*16 +: 16]) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] %s: Data mismatch at burst position %0d, expected %h, got %h", scenario, i, write_data[i*16 +: 16], read_data_arr[i*16 +: 16]);
            end
        end
        
        // Check burst termination (Dq should be high-Z after burst)
        @(negedge Clk);
        if (Dq !== 16'hZ) begin
            $fatal(1, "FAIL: [REQ_BURST_OPERATION] %s: Dq not high-Z after burst termination", scenario);
        end
        
        // Precharge for next test
        precharge_bank(2'b00);
    endtask
    
    // Task to test burst counter at specific value
    task check_burst_counter(input int burst_len, input int burst_type, input string scenario);
        logic [127:0] write_data;
        logic [127:0] read_data_arr;
        int i;
        
        // Initialize test data
        for (i = 0; i < 8; i++) begin
            write_data[i*16 +: 16] = 16'hB000 + i;
        end
        
        // Setup mode register
        load_mode_reg(2, burst_len, burst_type);
        
        // Activate row
        row_addr = 12'h456;
        activate_row(2'b01, row_addr);
        
        // Write burst
        write_burst(2'b01, 9'h020, write_data, burst_len);
        
        // Precharge and re-activate
        precharge_bank(2'b01);
        activate_row(2'b01, row_addr);
        
        // Read burst
        read_burst(2'b01, 9'h020, read_data_arr, burst_len);
        
        // Verify data
        for (i = 0; i < burst_len; i++) begin
            if (read_data_arr[i*16 +: 16] !== write_data[i*16 +: 16]) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] %s: Data mismatch at position %0d", scenario, i);
            end
        end
        
        // Check burst termination
        @(negedge Clk);
        if (Dq !== 16'hZ) begin
            $fatal(1, "FAIL: [REQ_BURST_OPERATION] %s: Dq not high-Z after burst termination", scenario);
        end
        
        precharge_bank(2'b01);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        initialize_signals();
        errors = 0;
        
        // Wait for initial stabilization
        repeat(5) @(posedge Clk);
        
        // Test sequential burst
        check_burst(2, 0, "sequential_burst_length_2");
        check_burst(4, 0, "sequential_burst_length_4");
        check_burst(8, 0, "sequential_burst_length_8");
        
        // Test interleaved burst
        check_burst(2, 1, "interleaved_burst_length_2");
        check_burst(4, 1, "interleaved_burst_length_4");
        check_burst(8, 1, "interleaved_burst_length_8");
        
        // Test burst length 1
        check_burst(1, 0, "read_burst_length_1");
        check_burst(1, 0, "write_burst_length_1");
        
        // Test burst counter at specific values
        check_burst_counter(1, 0, "burst_counter_at_1");
        check_burst_counter(2, 0, "burst_counter_at_2");
        check_burst_counter(4, 0, "burst_counter_at_4");
        check_burst_counter(8, 0, "burst_counter_at_8");
        
        // Test sequential write burst
        check_burst(4, 0, "sequential_write_burst");
        
        // Test interleaved write burst
        check_burst(4, 1, "interleaved_write_burst");
        
        // Test single location write
        check_burst(1, 0, "write_burst_single_location");
        
        // All tests passed
        $display("PASS: [REQ_BURST_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_BURST_OPERATION] Test timeout");
    end
    
endmodule
