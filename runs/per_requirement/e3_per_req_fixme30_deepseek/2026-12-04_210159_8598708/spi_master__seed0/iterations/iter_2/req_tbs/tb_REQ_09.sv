`timescale 1ns/1ps

module tb_REQ_09;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Testbench control signals
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data handling
    assign data = data_enable ? data_drive : 8'bz;
    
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
    task reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        data_enable = 0;
        data_drive = 8'h00;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to write data to DUT with proper timing
    task write_data(input [7:0] value);
        // Wait for clock edge, then drive signals with setup time
        @(negedge clk);
        #1;
        data_enable = 1;
        data_drive = value;
        wr = 1;
        // Hold through clock edge
        @(posedge clk);
        #1;
        wr = 0;
        data_enable = 0;
        // Wait for DUT to process write and update buffer status
        @(posedge clk);
        #1;
    endtask
    
    // Task to read data from DUT with proper timing
    task read_data();
        @(negedge clk);
        #1;
        rd = 1;
        @(posedge clk);
        #1;
        rd = 0;
        // Wait for DUT to process read and update charreceived
        @(posedge clk);
        #1;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_completion();
        // Wait for busy state to complete
        wait (ss == 1'b0);
        wait (ss == 1'b1);
        // Wait for DUT to update charreceived after completion
        @(posedge clk);
        #1;
    endtask
    
    // Task to check charreceived toggling
    task check_charreceived_toggle(input logic expected_value, input string test_name);
        if (charreceived !== expected_value) begin
            $fatal(1, "FAIL: [REQ_09] %s - charreceived expected %b, got %b", test_name, expected_value, charreceived);
        end
    endtask
    
    // Task to check buffempty
    task check_buffempty(input logic expected_value, input string test_name);
        if (buffempty !== expected_value) begin
            $fatal(1, "FAIL: [REQ_09] %s - buffempty expected %b, got %b", test_name, expected_value, buffempty);
        end
    endtask
    
    // Test 1: char_received_toggle - Verify charreceived toggles on word completion
    task test_char_received_toggle();
        logic initial_char;
        logic after_char;
        
        $display("Starting test: char_received_toggle");
        reset_dut();
        
        // Initial state check
        initial_char = charreceived;
        check_buffempty(1'b1, "initial buffempty");
        
        // Write data and wait for completion
        write_data(8'hA5);
        check_buffempty(1'b0, "buffempty after write");
        
        // Wait for transmission to complete
        wait_for_completion();
        
        // Check charreceived toggled
        after_char = charreceived;
        if (after_char === initial_char) begin
            $fatal(1, "FAIL: [REQ_09] char_received_toggle - charreceived did not toggle after completion");
        end
        
        // Check buffempty is high again
        check_buffempty(1'b1, "buffempty after completion");
        
        $display("Test char_received_toggle passed");
    endtask
    
    // Test 2: completion_with_unread_character - Verify charreceived doesn't toggle if previous char not read
    task test_completion_with_unread_character();
        logic char_before;
        logic char_after;
        
        $display("Starting test: completion_with_unread_character");
        reset_dut();
        
        // First transmission
        write_data(8'h55);
        wait_for_completion();
        
        // Capture charreceived state after first completion
        char_before = charreceived;
        
        // Second transmission without reading
        write_data(8'hAA);
        wait_for_completion();
        
        // Check charreceived did NOT toggle
        char_after = charreceived;
        if (char_after !== char_before) begin
            $fatal(1, "FAIL: [REQ_09] completion_with_unread_character - charreceived toggled with unread character");
        end
        
        $display("Test completion_with_unread_character passed");
    endtask
    
    // Test 3: read_clears_char - Verify read event acknowledges pending character
    task test_read_clears_char();
        logic char_before_read;
        logic char_after_read;
        
        $display("Starting test: read_clears_char");
        reset_dut();
        
        // Complete a transmission
        write_data(8'h3C);
        wait_for_completion();
        
        // Capture charreceived before read
        char_before_read = charreceived;
        
        // Read the data
        read_data();
        
        // Check charreceived toggled after read
        char_after_read = charreceived;
        if (char_after_read === char_before_read) begin
            $fatal(1, "FAIL: [REQ_09] read_clears_char - charreceived did not toggle after read");
        end
        
        // Now complete another transmission and verify charreceived toggles
        write_data(8'hC3);
        wait_for_completion();
        
        // charreceived should toggle now since previous was read
        if (charreceived === char_after_read) begin
            $fatal(1, "FAIL: [REQ_09] read_clears_char - charreceived did not toggle after read and new completion");
        end
        
        $display("Test read_clears_char passed");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr = 0;
        rd = 0;
        res_senderr = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        data_enable = 0;
        data_drive = 8'h00;
        
        // Run tests
        test_char_received_toggle();
        test_completion_with_unread_character();
        test_read_clears_char();
        
        // All tests passed
        $display("PASS: [REQ_09]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_09] Testbench timeout");
    end
    
endmodule
