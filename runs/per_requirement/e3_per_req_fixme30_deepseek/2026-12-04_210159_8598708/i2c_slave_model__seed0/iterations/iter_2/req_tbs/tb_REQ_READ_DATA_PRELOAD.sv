`timescale 1ns/1ps

module tb_REQ_READ_DATA_PRELOAD;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA line control
    assign sda = sda_drive;
    
    // Testbench signals
    logic [7:0] mem_data;
    logic [7:0] read_data;
    logic [7:0] mem_addr;
    integer i;
    
    // I2C timing parameters
    localparam HALF_PERIOD = 5;
    localparam FULL_PERIOD = 10;
    localparam SETTLE_TIME = 50;
    
    // Task: Generate start condition
    task start_condition();
        begin
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(HALF_PERIOD);
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Generate stop condition
    task stop_condition();
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(HALF_PERIOD);
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
            sda_drive = 1'bz;
            #(SETTLE_TIME);
        end
    endtask
    
    // Task: Send byte from master
    task send_byte(input [7:0] data);
        integer j;
        begin
            for (j = 7; j >= 0; j--) begin
                sda_drive = data[j];
                #(HALF_PERIOD);
                scl = 1'b1;
                #(FULL_PERIOD);
                scl = 1'b0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    // Task: Read byte from slave with proper timing
    task read_byte(output [7:0] data);
        integer j;
        begin
            // Release SDA and wait for DUT to drive it
            sda_drive = 1'bz;
            #(SETTLE_TIME);
            
            for (j = 7; j >= 0; j--) begin
                scl = 1'b1;
                #(HALF_PERIOD);
                data[j] = sda;
                #(HALF_PERIOD);
                scl = 1'b0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    // Task: Send ACK from master
    task send_ack();
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(FULL_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
            sda_drive = 1'bz;
            #(SETTLE_TIME);
        end
    endtask
    
    // Task: Send NACK from master
    task send_nack();
        begin
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(FULL_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
            sda_drive = 1'bz;
            #(SETTLE_TIME);
        end
    endtask
    
    // Task: Check slave ACK
    task check_ack();
        begin
            sda_drive = 1'bz;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(HALF_PERIOD);
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected ACK from slave");
            end
            #(HALF_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
            sda_drive = 1'bz;
            #(SETTLE_TIME);
        end
    endtask
    
    // Task: Write to DUT memory via I2C
    task write_memory(input [7:0] addr, input [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack();
            send_byte(addr);
            check_ack();
            send_byte(data);
            check_ack();
            stop_condition();
            #(SETTLE_TIME);
        end
    endtask
    
    // Task: Read from DUT memory via I2C
    task read_memory(input [7:0] addr, output [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack();
            send_byte(addr);
            check_ack();
            #(SETTLE_TIME);
            start_condition(); // Repeated start
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack();
            #(SETTLE_TIME); // Allow DUT to preload mem_do
            read_byte(data);
            send_nack();
            stop_condition();
            #(SETTLE_TIME);
        end
    endtask
    
    // Task: Verify write operation by reading back
    task verify_write(input [7:0] addr, input [7:0] expected);
        logic [7:0] verify_data;
        begin
            read_memory(addr, verify_data);
            if (verify_data !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Write verification failed at addr %h: expected %h, got %h", addr, expected, verify_data);
            end
        end
    endtask
    
    // Test: Verify read data preload
    task test_read_preload();
        begin
            // Test 1: Write known data to memory, then read it back
            mem_addr = 8'h00;
            mem_data = 8'hA5;
            write_memory(mem_addr, mem_data);
            verify_write(mem_addr, mem_data);
            
            // Read back and verify
            read_memory(mem_addr, read_data);
            if (read_data !== mem_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch: expected %h, got %h", mem_data, read_data);
            end
            
            // Test 2: Write different data to different address
            mem_addr = 8'h01;
            mem_data = 8'h5A;
            write_memory(mem_addr, mem_data);
            verify_write(mem_addr, mem_data);
            
            read_memory(mem_addr, read_data);
            if (read_data !== mem_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data);
            end
            
            // Test 3: Test with all 0xFF
            mem_addr = 8'h02;
            mem_data = 8'hFF;
            write_memory(mem_addr, mem_data);
            verify_write(mem_addr, mem_data);
            
            read_memory(mem_addr, read_data);
            if (read_data !== mem_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data);
            end
            
            // Test 4: Test with all 0x00
            mem_addr = 8'h03;
            mem_data = 8'h00;
            write_memory(mem_addr, mem_data);
            verify_write(mem_addr, mem_data);
            
            read_memory(mem_addr, read_data);
            if (read_data !== mem_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data);
            end
            
            // Test 5: Test with random patterns
            for (i = 0; i < 4; i++) begin
                mem_addr = i[7:0];
                mem_data = $urandom_range(0, 255);
                write_memory(mem_addr, mem_data);
                verify_write(mem_addr, mem_data);
                
                read_memory(mem_addr, read_data);
                if (read_data !== mem_data) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data);
                end
            end
            
            // Test 6: Verify preload by reading same address multiple times
            mem_addr = 8'h00;
            mem_data = 8'h3C;
            write_memory(mem_addr, mem_data);
            verify_write(mem_addr, mem_data);
            
            // Read multiple times to ensure consistent preload
            for (i = 0; i < 3; i++) begin
                read_memory(mem_addr, read_data);
                if (read_data !== mem_data) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Repeated read mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data);
                end
            end
            
            // Test 7: Verify preload with different addresses in sequence
            mem_addr = 8'h00;
            mem_data = 8'h11;
            write_memory(mem_addr, mem_data);
            verify_write(mem_addr, mem_data);
            
            mem_addr = 8'h01;
            mem_data = 8'h22;
            write_memory(mem_addr, mem_data);
            verify_write(mem_addr, mem_data);
            
            mem_addr = 8'h02;
            mem_data = 8'h33;
            write_memory(mem_addr, mem_data);
            verify_write(mem_addr, mem_data);
            
            mem_addr = 8'h03;
            mem_data = 8'h44;
            write_memory(mem_addr, mem_data);
            verify_write(mem_addr, mem_data);
            
            // Read back all addresses
            mem_addr = 8'h00;
            read_memory(mem_addr, read_data);
            if (read_data !== 8'h11) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Sequence read mismatch at addr %h: expected %h, got %h", mem_addr, 8'h11, read_data);
            end
            
            mem_addr = 8'h01;
            read_memory(mem_addr, read_data);
            if (read_data !== 8'h22) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Sequence read mismatch at addr %h: expected %h, got %h", mem_addr, 8'h22, read_data);
            end
            
            mem_addr = 8'h02;
            read_memory(mem_addr, read_data);
            if (read_data !== 8'h33) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Sequence read mismatch at addr %h: expected %h, got %h", mem_addr, 8'h33, read_data);
            end
            
            mem_addr = 8'h03;
            read_memory(mem_addr, read_data);
            if (read_data !== 8'h44) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Sequence read mismatch at addr %h: expected %h, got %h", mem_addr, 8'h44, read_data);
            end
        end
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #(FULL_PERIOD);
        
        // Run tests
        test_read_preload();
        
        // All tests passed
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #500000;
        $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Test timeout");
    end

endmodule
