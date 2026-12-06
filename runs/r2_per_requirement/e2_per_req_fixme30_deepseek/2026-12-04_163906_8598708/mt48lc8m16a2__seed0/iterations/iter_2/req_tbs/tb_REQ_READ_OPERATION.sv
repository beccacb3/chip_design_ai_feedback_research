`timescale 1ns/1ps

module tb_REQ_READ_OPERATION;
    // DUT interface
    logic [15:0] Dq;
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
    logic [15:0] sampled_data;
    logic [15:0] mem_data [0:3][0:15][0:31]; // [bank][row][col] - reduced for test
    int test_count;
    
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
    
    // Task to issue commands
    task automatic issue_command;
        input logic cs;
        input logic ras;
        input logic cas;
        input logic we;
        input logic [1:0] ba;
        input logic [11:0] addr;
        input logic [1:0] dqm;
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Ba = ba;
            Addr = addr;
            Dqm = dqm;
            Cke = 1;
        end
    endtask
    
    // Task to activate bank
    task automatic activate_bank;
        input logic [1:0] bank;
        input logic [11:0] row;
        begin
            issue_command(0, 0, 1, 1, bank, row, 2'b00);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank;
        input logic [1:0] bank;
        begin
            issue_command(0, 0, 1, 0, bank, 12'h400, 2'b00);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to write data
    task automatic write_data;
        input logic [1:0] bank;
        input logic [11:0] row;
        input logic [8:0] col;
        input logic [15:0] data;
        input logic [1:0] dqm;
        begin
            // Activate bank
            activate_bank(bank, row);
            #20; // tRCD
            
            // Write command
            issue_command(0, 1, 0, 0, bank, {3'b000, col}, dqm);
            @(posedge Clk);
            #1;
            Dq = data;
            @(posedge Clk);
            #1;
            Dq = 16'hZ;
            
            // Precharge
            precharge_bank(bank);
            #20; // tRP
            
            // Store expected data
            mem_data[bank][row[3:0]][col[4:0]] = data;
        end
    endtask
    
    // Task to read data with specific CAS latency
    task automatic perform_read;
        input logic [1:0] bank;
        input logic [11:0] row;
        input logic [8:0] col;
        input int cas_latency;
        input logic auto_precharge;
        output logic [15:0] data;
        begin
            // Activate bank
            activate_bank(bank, row);
            #20; // tRCD
            
            // Read command
            if (auto_precharge)
                issue_command(0, 1, 0, 1, bank, {3'b001, col}, 2'b00);
            else
                issue_command(0, 1, 0, 1, bank, {3'b000, col}, 2'b00);
            
            // Wait for CAS latency
            repeat (cas_latency) @(posedge Clk);
            #1;
            
            // Sample data
            data = Dq;
            
            // If auto precharge, wait for precharge
            if (auto_precharge) begin
                #20; // tRP
            end else begin
                precharge_bank(bank);
                #20; // tRP
            end
        end
    endtask
    
    // Test 1: Read with CAS latency 3
    task automatic test_read_cas_latency_3;
        begin
            $display("Testing read with CAS latency 3...");
            write_data(2'b00, 12'h000, 9'd0, 16'hA5A5, 2'b00);
            perform_read(2'b00, 12'h000, 9'd0, 3, 0, sampled_data);
            if (sampled_data !== 16'hA5A5)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] CAS latency 3 read mismatch: expected A5A5, got %h", sampled_data);
            test_count++;
        end
    endtask
    
    // Test 2: Read with CAS latency 2
    task automatic test_read_cas_latency_2;
        begin
            $display("Testing read with CAS latency 2...");
            write_data(2'b01, 12'h001, 9'd1, 16'h5A5A, 2'b00);
            perform_read(2'b01, 12'h001, 9'd1, 2, 0, sampled_data);
            if (sampled_data !== 16'h5A5A)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] CAS latency 2 read mismatch: expected 5A5A, got %h", sampled_data);
            test_count++;
        end
    endtask
    
    // Test 3: Read with auto precharge
    task automatic test_read_auto_precharge;
        begin
            $display("Testing read with auto precharge...");
            write_data(2'b10, 12'h002, 9'd2, 16'h1234, 2'b00);
            perform_read(2'b10, 12'h002, 9'd2, 3, 1, sampled_data);
            if (sampled_data !== 16'h1234)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Auto precharge read mismatch: expected 1234, got %h", sampled_data);
            test_count++;
        end
    endtask
    
    // Test 4: Read from all banks
    task automatic test_read_all_banks;
        begin
            $display("Testing read from all banks...");
            
            // Bank 0
            write_data(2'b00, 12'h003, 9'd3, 16'h1111, 2'b00);
            perform_read(2'b00, 12'h003, 9'd3, 3, 0, sampled_data);
            if (sampled_data !== 16'h1111)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank0 read mismatch: expected 1111, got %h", sampled_data);
            test_count++;
            
            // Bank 1
            write_data(2'b01, 12'h004, 9'd4, 16'h2222, 2'b00);
            perform_read(2'b01, 12'h004, 9'd4, 3, 0, sampled_data);
            if (sampled_data !== 16'h2222)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank1 read mismatch: expected 2222, got %h", sampled_data);
            test_count++;
            
            // Bank 2
            write_data(2'b10, 12'h005, 9'd5, 16'h3333, 2'b00);
            perform_read(2'b10, 12'h005, 9'd5, 3, 0, sampled_data);
            if (sampled_data !== 16'h3333)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank2 read mismatch: expected 3333, got %h", sampled_data);
            test_count++;
            
            // Bank 3
            write_data(2'b11, 12'h006, 9'd6, 16'h4444, 2'b00);
            perform_read(2'b11, 12'h006, 9'd6, 3, 0, sampled_data);
            if (sampled_data !== 16'h4444)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank3 read mismatch: expected 4444, got %h", sampled_data);
            test_count++;
        end
    endtask
    
    // Test 5: Read transfer between banks
    task automatic test_read_transfer;
        begin
            $display("Testing read transfer between banks...");
            
            // Write to all banks
            write_data(2'b00, 12'h007, 9'd7, 16'hABCD, 2'b00);
            write_data(2'b01, 12'h008, 9'd8, 16'hBCDE, 2'b00);
            write_data(2'b10, 12'h009, 9'd9, 16'hCDEF, 2'b00);
            write_data(2'b11, 12'h00A, 9'd10, 16'hDEF0, 2'b00);
            
            // Read from all banks
            perform_read(2'b00, 12'h007, 9'd7, 3, 0, sampled_data);
            if (sampled_data !== 16'hABCD)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Transfer Bank0 read mismatch: expected ABCD, got %h", sampled_data);
            test_count++;
            
            perform_read(2'b01, 12'h008, 9'd8, 3, 0, sampled_data);
            if (sampled_data !== 16'hBCDE)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Transfer Bank1 read mismatch: expected BCDE, got %h", sampled_data);
            test_count++;
            
            perform_read(2'b10, 12'h009, 9'd9, 3, 0, sampled_data);
            if (sampled_data !== 16'hCDEF)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Transfer Bank2 read mismatch: expected CDEF, got %h", sampled_data);
            test_count++;
            
            perform_read(2'b11, 12'h00A, 9'd10, 3, 0, sampled_data);
            if (sampled_data !== 16'hDEF0)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Transfer Bank3 read mismatch: expected DEF0, got %h", sampled_data);
            test_count++;
        end
    endtask
    
    // Test 6: Read without auto precharge
    task automatic test_read_without_auto_precharge;
        begin
            $display("Testing read without auto precharge...");
            write_data(2'b00, 12'h00B, 9'd11, 16'h9876, 2'b00);
            perform_read(2'b00, 12'h00B, 9'd11, 3, 0, sampled_data);
            if (sampled_data !== 16'h9876)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read without auto precharge mismatch: expected 9876, got %h", sampled_data);
            test_count++;
        end
    endtask
    
    // Test 7: Read with DQM masking
    task automatic test_read_dqm;
        begin
            $display("Testing read with DQM masking...");
            
            // Write data
            write_data(2'b00, 12'h00C, 9'd12, 16'hFF00, 2'b00);
            
            // Read with DQM[0] = 1 (mask lower byte)
            activate_bank(2'b00, 12'h00C);
            #20;
            issue_command(0, 1, 0, 1, 2'b00, {3'b000, 9'd12}, 2'b01);
            repeat (3) @(posedge Clk);
            #1;
            sampled_data = Dq;
            if (sampled_data[7:0] !== 8'h00)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM[0] masking failed: lower byte not masked");
            if (sampled_data[15:8] !== 8'hFF)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM[0] masking failed: upper byte corrupted");
            test_count++;
            
            precharge_bank(2'b00);
            #20;
            
            // Read with DQM[1] = 1 (mask upper byte)
            activate_bank(2'b00, 12'h00C);
            #20;
            issue_command(0, 1, 0, 1, 2'b00, {3'b000, 9'd12}, 2'b10);
            repeat (3) @(posedge Clk);
            #1;
            sampled_data = Dq;
            if (sampled_data[15:8] !== 8'h00)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM[1] masking failed: upper byte not masked");
            if (sampled_data[7:0] !== 8'h00)
                $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM[1] masking failed: lower byte corrupted");
            test_count++;
            
            precharge_bank(2'b00);
            #20;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Ba = 2'b00;
        Addr = 12'h000;
        Dqm = 2'b00;
        Dq = 16'hZ;
        test_count = 0;
        
        // Wait for reset
        #20;
        Cke = 1;
        #10;
        
        // Run tests
        test_read_cas_latency_3();
        test_read_cas_latency_2();
        test_read_auto_precharge();
        test_read_all_banks();
        test_read_transfer();
        test_read_without_auto_precharge();
        test_read_dqm();
        
        // Report results
        $display("PASS: [REQ_READ_OPERATION]");
        $display("Total tests passed: %0d", test_count);
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Simulation timeout");
    end

endmodule
