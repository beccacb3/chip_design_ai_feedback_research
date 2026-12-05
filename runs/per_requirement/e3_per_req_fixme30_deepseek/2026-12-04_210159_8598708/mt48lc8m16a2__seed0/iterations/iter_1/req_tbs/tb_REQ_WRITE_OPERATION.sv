`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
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
    logic [15:0] expected_data [4][1024];
    logic [15:0] read_data_value;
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
    task automatic issue_command(
        input logic cs_n, ras_n, cas_n, we_n,
        input logic [11:0] addr,
        input logic [1:0] ba,
        input logic [1:0] dqm
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Addr = addr;
        Ba = ba;
        Dqm = dqm;
        Cke = 1;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to activate a bank
    task automatic activate_bank(input logic [1:0] bank, input logic [11:0] row);
        issue_command(0, 0, 1, 1, row, bank, 2'b00);
        #20; // tRCD
    endtask
    
    // Task to precharge a bank
    task automatic precharge_bank(input logic [1:0] bank);
        issue_command(0, 0, 1, 0, 12'b010000000000, bank, 2'b00);
        #20; // tRP
    endtask
    
    // Task to write data
    task automatic write_data(
        input logic [1:0] bank,
        input logic [11:0] col,
        input logic [15:0] data,
        input logic [1:0] dqm,
        input logic auto_precharge
    );
        logic [11:0] addr;
        addr = auto_precharge ? {col[8:0], 3'b010} : {col[8:0], 3'b000};
        issue_command(0, 1, 0, 0, addr, bank, dqm);
        // Drive data on the next clock edge after command
        @(negedge Clk);
        Dq = data;
        @(posedge Clk);
        #1;
        Dq = 16'bz;
    endtask
    
    // Task to read data
    task automatic read_memory(
        input logic [1:0] bank,
        input logic [11:0] col,
        output logic [15:0] data,
        input logic auto_precharge
    );
        logic [11:0] addr;
        addr = auto_precharge ? {col[8:0], 3'b010} : {col[8:0], 3'b000};
        issue_command(0, 1, 0, 1, addr, bank, 2'b00);
        #20; // CAS latency
        @(posedge Clk);
        #1;
        data = Dq;
    endtask
    
    // Task to load mode register
    task automatic load_mode_register;
        // Set CAS latency = 2, burst length = 1
        issue_command(0, 0, 0, 0, 12'b000000100000, 2'b00, 2'b00);
        #20;
    endtask
    
    // Task to initialize memory
    task automatic init_memory;
        // Initialize all banks
        for (int b = 0; b < 4; b++) begin
            precharge_bank(b);
        end
        load_mode_register();
        // Initialize expected data
        for (int b = 0; b < 4; b++) begin
            for (int c = 0; c < 1024; c++) begin
                expected_data[b][c] = 16'h0000;
            end
        end
    endtask
    
    // Task to verify write operation
    task automatic verify_write(
        input logic [1:0] bank,
        input logic [11:0] col,
        input logic [15:0] expected,
        input string scenario
    );
        logic [15:0] actual;
        // Activate bank
        activate_bank(bank, 12'h000);
        // Read data
        read_memory(bank, col, actual, 0);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Expected %h, got %h at bank %0d col %0d", 
                   scenario, expected, actual, bank, col);
        end
        // Precharge
        precharge_bank(bank);
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        test_count = 0;
        Dq = 16'bz;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        Dqm = 2'b00;
        
        #10;
        init_memory();
        
        // Test write_command - basic write
        begin
            automatic logic [1:0] bank = 2'b00;
            automatic logic [11:0] col = 12'h000;
            automatic logic [15:0] data = 16'hA5A5;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_command");
            expected_data[bank][col] = data;
            test_count++;
        end
        
        // Test write_with_auto_precharge
        begin
            automatic logic [1:0] bank = 2'b01;
            automatic logic [11:0] col = 12'h001;
            automatic logic [15:0] data = 16'h5A5A;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 1);
            #20; // Wait for auto precharge
            // Verify bank is precharged by activating and reading
            activate_bank(bank, 12'h000);
            read_memory(bank, col, read_data_value, 0);
            if (read_data_value !== data) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_with_auto_precharge: Expected %h, got %h", data, read_data_value);
            end
            precharge_bank(bank);
            expected_data[bank][col] = data;
            test_count++;
        end
        
        // Test write_bank0
        begin
            automatic logic [1:0] bank = 2'b00;
            automatic logic [11:0] col = 12'h002;
            automatic logic [15:0] data = 16'h1234;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_bank0");
            expected_data[bank][col] = data;
            test_count++;
        end
        
        // Test write_bank1
        begin
            automatic logic [1:0] bank = 2'b01;
            automatic logic [11:0] col = 12'h003;
            automatic logic [15:0] data = 16'h5678;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_bank1");
            expected_data[bank][col] = data;
            test_count++;
        end
        
        // Test write_bank2
        begin
            automatic logic [1:0] bank = 2'b10;
            automatic logic [11:0] col = 12'h004;
            automatic logic [15:0] data = 16'h9ABC;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_bank2");
            expected_data[bank][col] = data;
            test_count++;
        end
        
        // Test write_bank3
        begin
            automatic logic [1:0] bank = 2'b11;
            automatic logic [11:0] col = 12'h005;
            automatic logic [15:0] data = 16'hDEF0;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_bank3");
            expected_data[bank][col] = data;
            test_count++;
        end
        
        // Test write_transfer_bank0 - multiple writes to same bank
        begin
            automatic logic [1:0] bank = 2'b00;
            automatic logic [11:0] col1 = 12'h010;
            automatic logic [11:0] col2 = 12'h011;
            automatic logic [15:0] data1 = 16'h1111;
            automatic logic [15:0] data2 = 16'h2222;
            activate_bank(bank, 12'h000);
            write_data(bank, col1, data1, 2'b00, 0);
            write_data(bank, col2, data2, 2'b00, 0);
            verify_write(bank, col1, data1, "write_transfer_bank0_col1");
            verify_write(bank, col2, data2, "write_transfer_bank0_col2");
            expected_data[bank][col1] = data1;
            expected_data[bank][col2] = data2;
            test_count++;
        end
        
        // Test write_transfer_bank1
        begin
            automatic logic [1:0] bank = 2'b01;
            automatic logic [11:0] col1 = 12'h012;
            automatic logic [11:0] col2 = 12'h013;
            automatic logic [15:0] data1 = 16'h3333;
            automatic logic [15:0] data2 = 16'h4444;
            activate_bank(bank, 12'h000);
            write_data(bank, col1, data1, 2'b00, 0);
            write_data(bank, col2, data2, 2'b00, 0);
            verify_write(bank, col1, data1, "write_transfer_bank1_col1");
            verify_write(bank, col2, data2, "write_transfer_bank1_col2");
            expected_data[bank][col1] = data1;
            expected_data[bank][col2] = data2;
            test_count++;
        end
        
        // Test write_transfer_bank2
        begin
            automatic logic [1:0] bank = 2'b10;
            automatic logic [11:0] col1 = 12'h014;
            automatic logic [11:0] col2 = 12'h015;
            automatic logic [15:0] data1 = 16'h5555;
            automatic logic [15:0] data2 = 16'h6666;
            activate_bank(bank, 12'h000);
            write_data(bank, col1, data1, 2'b00, 0);
            write_data(bank, col2, data2, 2'b00, 0);
            verify_write(bank, col1, data1, "write_transfer_bank2_col1");
            verify_write(bank, col2, data2, "write_transfer_bank2_col2");
            expected_data[bank][col1] = data1;
            expected_data[bank][col2] = data2;
            test_count++;
        end
        
        // Test write_transfer_bank3
        begin
            automatic logic [1:0] bank = 2'b11;
            automatic logic [11:0] col1 = 12'h016;
            automatic logic [11:0] col2 = 12'h017;
            automatic logic [15:0] data1 = 16'h7777;
            automatic logic [15:0] data2 = 16'h8888;
            activate_bank(bank, 12'h000);
            write_data(bank, col1, data1, 2'b00, 0);
            write_data(bank, col2, data2, 2'b00, 0);
            verify_write(bank, col1, data1, "write_transfer_bank3_col1");
            verify_write(bank, col2, data2, "write_transfer_bank3_col2");
            expected_data[bank][col1] = data1;
            expected_data[bank][col2] = data2;
            test_count++;
        end
        
        // Test write_without_auto_precharge
        begin
            automatic logic [1:0] bank = 2'b00;
            automatic logic [11:0] col = 12'h018;
            automatic logic [15:0] data = 16'hABCD;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            // Verify bank still active
            read_memory(bank, col, read_data_value, 0);
            if (read_data_value !== data) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_without_auto_precharge: Expected %h, got %h", data, read_data_value);
            end
            precharge_bank(bank);
            expected_data[bank][col] = data;
            test_count++;
        end
        
        // Test write_unmasked
        begin
            automatic logic [1:0] bank = 2'b01;
            automatic logic [11:0] col = 12'h019;
            automatic logic [15:0] data = 16'hF0F0;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_unmasked");
            expected_data[bank][col] = data;
            test_count++;
        end
        
        // Test write_low_byte_masked
        begin
            automatic logic [1:0] bank = 2'b10;
            automatic logic [11:0] col = 12'h01A;
            automatic logic [15:0] data = 16'hFFFF;
            automatic logic [15:0] expected;
            // First write known data
            activate_bank(bank, 12'h000);
            write_data(bank, col, 16'h0000, 2'b00, 0);
            // Now write with low byte masked
            write_data(bank, col, data, 2'b01, 0);
            expected = {data[15:8], 8'h00};
            verify_write(bank, col, expected, "write_low_byte_masked");
            expected_data[bank][col] = expected;
            test_count++;
        end
        
        // Test write_high_byte_masked
        begin
            automatic logic [1:0] bank = 2'b11;
            automatic logic [11:0] col = 12'h01B;
            automatic logic [15:0] data = 16'hFFFF;
            automatic logic [15:0] expected;
            // First write known data
            activate_bank(bank, 12'h000);
            write_data(bank, col, 16'h0000, 2'b00, 0);
            // Now write with high byte masked
            write_data(bank, col, data, 2'b10, 0);
            expected = {8'h00, data[7:0]};
            verify_write(bank, col, expected, "write_high_byte_masked");
            expected_data[bank][col] = expected;
            test_count++;
        end
        
        // Test write_both_bytes_masked
        begin
            automatic logic [1:0] bank = 2'b00;
            automatic logic [11:0] col = 12'h01C;
            automatic logic [15:0] data = 16'hFFFF;
            automatic logic [15:0] expected;
            // First write known data
            activate_bank(bank, 12'h000);
            write_data(bank, col, 16'h1234, 2'b00, 0);
            // Now write with both bytes masked
            write_data(bank, col, data, 2'b11, 0);
            expected = 16'h1234;
            verify_write(bank, col, expected, "write_both_bytes_masked");
            expected_data[bank][col] = expected;
            test_count++;
        end
        
        // Final check - verify all writes preserved
        begin
            // Verify bank0 writes
            activate_bank(2'b00, 12'h000);
            read_memory(2'b00, 12'h000, read_data_value, 0);
            if (read_data_value !== 16'hA5A5) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col0");
            read_memory(2'b00, 12'h002, read_data_value, 0);
            if (read_data_value !== 16'h1234) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col2");
            read_memory(2'b00, 12'h010, read_data_value, 0);
            if (read_data_value !== 16'h1111) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col10");
            read_memory(2'b00, 12'h011, read_data_value, 0);
            if (read_data_value !== 16'h2222) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col11");
            read_memory(2'b00, 12'h018, read_data_value, 0);
            if (read_data_value !== 16'hABCD) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col18");
            read_memory(2'b00, 12'h01C, read_data_value, 0);
            if (read_data_value !== 16'h1234) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col1C");
            precharge_bank(2'b00);
            
            // Verify bank1 writes
            activate_bank(2'b01, 12'h000);
            read_memory(2'b01, 12'h001, read_data_value, 0);
            if (read_data_value !== 16'h5A5A) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col1");
            read_memory(2'b01, 12'h003, read_data_value, 0);
            if (read_data_value !== 16'h5678) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col3");
            read_memory(2'b01, 12'h012, read_data_value, 0);
            if (read_data_value !== 16'h3333) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col12");
            read_memory(2'b01, 12'h013, read_data_value, 0);
            if (read_data_value !== 16'h4444) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col13");
            read_memory(2'b01, 12'h019, read_data_value, 0);
            if (read_data_value !== 16'hF0F0) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col19");
            precharge_bank(2'b01);
            
            // Verify bank2 writes
            activate_bank(2'b10, 12'h000);
            read_memory(2'b10, 12'h004, read_data_value, 0);
            if (read_data_value !== 16'h9ABC) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank2 col4");
            read_memory(2'b10, 12'h014, read_data_value, 0);
            if (read_data_value !== 16'h5555) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank2 col14");
            read_memory(2'b10, 12'h015, read_data_value, 0);
            if (read_data_value !== 16'h6666) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank2 col15");
            read_memory(2'b10, 12'h01A, read_data_value, 0);
            if (read_data_value !== 16'hFF00) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank2 col1A");
            precharge_bank(2'b10);
            
            // Verify bank3 writes
            activate_bank(2'b11, 12'h000);
            read_memory(2'b11, 12'h005, read_data_value, 0);
            if (read_data_value !== 16'hDEF0) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank3 col5");
            read_memory(2'b11, 12'h016, read_data_value, 0);
            if (read_data_value !== 16'h7777) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank3 col16");
            read_memory(2'b11, 12'h017, read_data_value, 0);
            if (read_data_value !== 16'h8888) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank3 col17");
            read_memory(2'b11, 12'h01B, read_data_value, 0);
            if (read_data_value !== 16'h00FF) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank3 col1B");
            precharge_bank(2'b11);
        end
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
endmodule
