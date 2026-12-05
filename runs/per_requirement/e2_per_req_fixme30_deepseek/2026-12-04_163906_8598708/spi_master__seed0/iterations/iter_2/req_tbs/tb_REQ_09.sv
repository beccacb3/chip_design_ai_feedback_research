`timescale 1ns/1ps

module tb_REQ_09;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic [7:0] data_drive;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench control signals
    logic [7:0] read_data;
    logic charreceived_prev;
    logic [7:0] expected_data;
    logic test_complete;
    
    // Bidirectional data bus drive
    assign data = (wr) ? data_drive : 8'hZ;
    
    // DUT instantiation
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            data_drive = 8'h00;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            charreceived_prev = 0;
            expected_data = 8'h00;
            test_complete = 0;
            repeat (5) @(posedge clk);
            rst = 0;
            @(posedge clk);
        end
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission;
        begin
            // Wait for busy state to complete
            wait (ss == 1'b0);
            wait (ss == 1'b1);
            // Wait a few more clocks for charreceived to settle
            repeat (5) @(posedge clk);
        end
    endtask
    
    // Task to write data to SPI
    task write_data(input [7:0] write_val);
        begin
            @(posedge clk);
            data_drive = write_val;
            wr = 1;
            @(posedge clk);
            wr = 0;
            data_drive = 8'h00;
        end
    endtask
    
    // Task to read data from SPI and wait for charreceived toggle
    task read_data_from_spi;
        begin
            logic [7:0] charreceived_before;
            charreceived_before = charreceived;
            
            @(posedge clk);
            rd = 1;
            @(posedge clk);
            rd = 0;
            
            // Wait for charreceived to toggle with timeout
            fork
                begin
                    // Wait for toggle
                    wait (charreceived != charreceived_before);
                end
                begin
                    // Timeout after 100 clocks
                    repeat (100) @(posedge clk);
                    $fatal(1, "FAIL: [REQ_09] read_data_from_spi - charreceived did not toggle within timeout");
                end
            join_any
            disable fork;
            
            // Wait for stable state
            @(posedge clk);
        end
    endtask
    
    // Task to wait for charreceived toggle with timeout
    task wait_for_char_toggle(input logic expected_toggle);
        begin
            logic charreceived_before;
            charreceived_before = charreceived;
            
            if (expected_toggle) begin
                // Wait for toggle
                fork
                    begin
                        wait (charreceived != charreceived_before);
                    end
                    begin
                        // Timeout after 100 clocks
                        repeat (100) @(posedge clk);
                        $fatal(1, "FAIL: [REQ_09] wait_for_char_toggle - charreceived did not toggle within timeout");
                    end
                join_any
                disable fork;
            end else begin
                // Wait for stable state (no toggle expected)
                repeat (5) @(posedge clk);
                if (charreceived != charreceived_before) begin
                    $fatal(1, "FAIL: [REQ_09] wait_for_char_toggle - charreceived toggled when not expected");
                end
            end
            
            // Wait for stable state
            @(posedge clk);
        end
    endtask
    
    // Test 1: char_received_toggle - Verify charreceived toggles on word completion
    task test_char_received_toggle;
        begin
            $display("Starting test: char_received_toggle");
            
            // Reset DUT
            reset_dut();
            
            // Write data to initiate transmission
            write_data(8'hA5);
            
            // Record initial charreceived state
            charreceived_prev = charreceived;
            
            // Wait for transmission to complete
            wait_for_transmission();
            
            // Check that charreceived toggled after word completion
            if (charreceived == charreceived_prev) begin
                $fatal(1, "FAIL: [REQ_09] char_received_toggle - charreceived did not toggle after word completion");
            end
            
            // Read the data to clear the pending character
            read_data_from_spi();
            
            // Verify charreceived toggles on read
            charreceived_prev = charreceived;
            wait_for_char_toggle(1);
            if (charreceived == charreceived_prev) begin
                $fatal(1, "FAIL: [REQ_09] char_received_toggle - charreceived did not toggle on read");
            end
            
            $display("Test char_received_toggle passed");
        end
    endtask
    
    // Test 2: completion_with_unread_character - Verify no toggle if previous char not read
    task test_completion_with_unread_character;
        begin
            $display("Starting test: completion_with_unread_character");
            
            // Reset DUT
            reset_dut();
            
            // Write first data
            write_data(8'h5A);
            
            // Wait for first transmission to complete
            wait_for_transmission();
            
            // Record charreceived state after first transmission
            charreceived_prev = charreceived;
            
            // Write second data without reading first
            write_data(8'h3C);
            
            // Wait for second transmission to complete
            wait_for_transmission();
            
            // Check that charreceived did NOT toggle (previous char still pending)
            wait_for_char_toggle(0);
            if (charreceived != charreceived_prev) begin
                $fatal(1, "FAIL: [REQ_09] completion_with_unread_character - charreceived toggled with unread character");
            end
            
            // Now read to clear the pending character
            read_data_from_spi();
            
            // Verify charreceived toggles on read
            charreceived_prev = charreceived;
            wait_for_char_toggle(1);
            if (charreceived == charreceived_prev) begin
                $fatal(1, "FAIL: [REQ_09] completion_with_unread_character - charreceived did not toggle on read after clearing");
            end
            
            $display("Test completion_with_unread_character passed");
        end
    endtask
    
    // Test 3: read_clears_char - Verify read clears pending character
    task test_read_clears_char;
        begin
            $display("Starting test: read_clears_char");
            
            // Reset DUT
            reset_dut();
            
            // Write data
            write_data(8'hC3);
            
            // Wait for transmission to complete
            wait_for_transmission();
            
            // Verify charreceived is set (toggled from initial)
            if (charreceived == 0) begin
                $fatal(1, "FAIL: [REQ_09] read_clears_char - charreceived not set after transmission");
            end
            
            // Read the data
            read_data_from_spi();
            
            // Verify charreceived toggles (clears the pending flag)
            charreceived_prev = charreceived;
            wait_for_char_toggle(1);
            if (charreceived == charreceived_prev) begin
                $fatal(1, "FAIL: [REQ_09] read_clears_char - charreceived did not toggle on read");
            end
            
            // Write another data to verify new transmission can toggle charreceived
            write_data(8'h0F);
            
            // Wait for transmission to complete
            wait_for_transmission();
            
            // Verify charreceived toggles again (new character received)
            charreceived_prev = charreceived;
            wait_for_char_toggle(1);
            if (charreceived == charreceived_prev) begin
                $fatal(1, "FAIL: [REQ_09] read_clears_char - charreceived did not toggle for new character after read");
            end
            
            $display("Test read_clears_char passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        charreceived_prev = 0;
        expected_data = 8'h00;
        test_complete = 0;
        
        // Run all tests
        test_char_received_toggle();
        test_completion_with_unread_character();
        test_read_clears_char();
        
        // All tests passed
        test_complete = 1;
        $display("PASS: [REQ_09]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        if (!test_complete) begin
            $fatal(1, "FAIL: [REQ_09] Test timeout - simulation did not complete");
        end
    end
    
endmodule
