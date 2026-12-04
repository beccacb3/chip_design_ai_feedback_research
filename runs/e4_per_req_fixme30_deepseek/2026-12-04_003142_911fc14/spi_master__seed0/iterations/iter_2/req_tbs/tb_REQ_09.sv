`timescale 1ns/1ps

module tb_REQ_09;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;  // Changed to wire for inout port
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
    
    // Testbench control
    integer test_count = 0;
    logic [7:0] write_val;  // For driving data bus
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(8),
        .PRESCALLER_SIZE(8)
    ) dut (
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
    
    // Drive data bus - only when writing
    assign data = (wr) ? write_val : 8'hzz;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            write_val = 8'h00;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to wait for buffempty
    task wait_for_empty();
        begin
            wait(buffempty == 1);
            @(negedge clk);
        end
    endtask
    
    // Task to write data
    task write_data(input [7:0] write_val_in);
        begin
            @(negedge clk);
            write_val = write_val_in;
            wr = 1;
            @(negedge clk);
            wr = 0;
            write_val = 8'h00;
        end
    endtask
    
    // Task to read data
    task read_data();
        begin
            @(negedge clk);
            rd = 1;
            @(negedge clk);
            rd = 0;
        end
    endtask
    
    // Task to wait for transmission completion
    task wait_for_completion();
        logic prev_char;
        begin
            prev_char = charreceived;
            wait(charreceived != prev_char);
            @(negedge clk);
        end
    endtask
    
    // Task to check charreceived toggles
    task check_char_toggle(input logic expected_toggle);
        logic prev_char;
        begin
            prev_char = charreceived;
            wait_for_completion();
            if (expected_toggle) begin
                if (charreceived == prev_char) begin
                    $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on word completion");
                end
            end else begin
                if (charreceived != prev_char) begin
                    $fatal(1, "FAIL: [REQ_09] charreceived toggled when previous character pending");
                end
            end
        end
    endtask
    
    // Test 1: char_received_toggle - Verify charreceived toggles on word completion
    task test_char_received_toggle();
        begin
            $display("Test: char_received_toggle");
            reset_dut();
            wait_for_empty();
            
            // Write data and wait for transmission
            write_data(8'hA5);
            wait_for_completion();
            
            // Verify charreceived toggled
            check_char_toggle(1);
            
            // Read to clear pending character
            read_data();
            @(negedge clk);
            
            // Write another data and verify toggle again
            write_data(8'h5A);
            wait_for_completion();
            check_char_toggle(1);
            
            read_data();
            @(negedge clk);
            test_count++;
        end
    endtask
    
    // Test 2: completion_with_unread_character - Verify no toggle if previous char unread
    task test_completion_with_unread_character();
        logic prev_char;
        begin
            $display("Test: completion_with_unread_character");
            reset_dut();
            wait_for_empty();
            
            // Write first data
            write_data(8'h11);
            wait_for_completion();
            check_char_toggle(1);
            
            // Write second data without reading first
            write_data(8'h22);
            
            // Wait for second transmission to complete
            // charreceived should NOT toggle because previous char is pending
            prev_char = charreceived;
            wait_for_completion();
            
            if (charreceived != prev_char) begin
                $fatal(1, "FAIL: [REQ_09] charreceived toggled with unread previous character");
            end
            
            // Read to clear pending character
            read_data();
            @(negedge clk);
            
            // Now write another and verify it toggles
            write_data(8'h33);
            wait_for_completion();
            check_char_toggle(1);
            
            read_data();
            @(negedge clk);
            test_count++;
        end
    endtask
    
    // Test 3: read_clears_char - Verify read clears pending character
    task test_read_clears_char();
        begin
            $display("Test: read_clears_char");
            reset_dut();
            wait_for_empty();
            
            // Write data and wait for completion
            write_data(8'h44);
            wait_for_completion();
            check_char_toggle(1);
            
            // Read to clear pending character
            read_data();
            @(negedge clk);
            
            // Write another data - should toggle now
            write_data(8'h55);
            wait_for_completion();
            check_char_toggle(1);
            
            read_data();
            @(negedge clk);
            test_count++;
        end
    endtask
    
    // Test 4: Multiple completions with reads between
    task test_multiple_completions();
        begin
            $display("Test: multiple_completions");
            reset_dut();
            wait_for_empty();
            
            // Perform multiple write/read cycles
            for (int i = 0; i < 5; i++) begin
                write_data(8'h60 + i);
                wait_for_completion();
                check_char_toggle(1);
                read_data();
                @(negedge clk);
            end
            
            test_count++;
        end
    endtask
    
    // Test 5: Verify no toggle when writing while previous char pending
    task test_write_while_pending();
        logic prev_char;
        begin
            $display("Test: write_while_pending");
            reset_dut();
            wait_for_empty();
            
            // Write first data
            write_data(8'h70);
            wait_for_completion();
            check_char_toggle(1);
            
            // Write second data without reading
            write_data(8'h71);
            
            // Wait for completion - should not toggle
            prev_char = charreceived;
            wait_for_completion();
            
            if (charreceived != prev_char) begin
                $fatal(1, "FAIL: [REQ_09] charreceived toggled with pending character");
            end
            
            // Read to clear
            read_data();
            @(negedge clk);
            
            // Write third data - should toggle
            write_data(8'h72);
            wait_for_completion();
            check_char_toggle(1);
            
            read_data();
            @(negedge clk);
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        write_val = 8'h00;
        wr = 0;
        rd = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        
        // Run tests
        test_char_received_toggle();
        test_completion_with_unread_character();
        test_read_clears_char();
        test_multiple_completions();
        test_write_while_pending();
        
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
